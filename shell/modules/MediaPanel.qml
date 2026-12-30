// =============================================================================
// Media island (Dynamic Island from the media segment).
// Wide, minimal layout: blurred album art as an ambient backdrop, cover with
// crossfade on track change, an animated equalizer as the playing indicator,
// a filled accent play button and the position in the song as a full round
// bar to drag (SeekBar.qml), its times below the ends. The cover steps back while the music rests.
// The MPRIS player comes from SystemState; Space toggles playback.
// With Spotify the island has a lower half (media/Browse.qml): the playlists
// and a search through all songs. The button next to the player's name opens
// it, and so does typing.
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import "../theme"
import "../scenes"
import "../liquid"
import "../services"
import "./media"

IslandPanel {
    id: media
    sign: "media"
    scene: Component { MediaScene { panel: media } }

    panelWidth: Theme.islandWide
    cascade: deck
    readonly property int deckHeight: Theme.liquid ? 330 : Theme.milk ? 252 : 232
    readonly property int browseHeight: 420
    panelHeight: player === null ? 200 : deckHeight + (browsing ? browseHeight : 0)
    focusTarget: content

    readonly property var player: SystemState.player
    readonly property bool playing: SystemState.playerPlaying

    // ---- The lower half ----
    readonly property bool canBrowse: player?.supportedUriSchemes?.includes("spotify") ?? false
    property bool wantBrowse: false
    property Item stageBrowse: null      // the one of the glass scene
    readonly property bool browsing: wantBrowse && canBrowse
    function openBrowse(text) {
        if (!canBrowse) return;
        wantBrowse = true;
        (stageBrowse ?? browse).start(text);
    }
    function closeBrowse() {
        wantBrowse = false;
        content.forceActiveFocus();
    }
    onAboutToOpen: wantBrowse = false

    // ---- Starting the app: it opens on its own workspace, the island waits ----
    property bool starting: false
    Timer { running: media.starting; interval: 25000; onTriggered: media.starting = false }
    onPlayerChanged: {
        if (!player || !starting) return;
        starting = false;
        // Fresh from the start there is no song yet: offer some
        if (expanded) Qt.callLater(() => { if ((player?.trackTitle ?? "") === "") openBrowse(""); });
    }

    function fmt(secs) {
        if (!isFinite(secs) || secs < 0) return "0:00";
        const s = Math.floor(secs);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // Refresh the position readout once a second while open
    property int tick: 0
    Timer {
        interval: 1000
        running: media.shown && media.playing
        repeat: true
        onTriggered: media.tick++
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Space && media.player) {
                media.player.togglePlaying();
                ev.accepted = true;
            } else if (ev.key === Qt.Key_Escape && media.browsing) {
                media.closeBrowse();     // back to the song first, the next one closes
                ev.accepted = true;
            } else if (media.canBrowse && !media.browsing && /^[^\s\x00-\x1f\x7f]$/.test(ev.text)
                       && !(ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                media.openBrowse(ev.text);
                ev.accepted = true;
            }
        }

        // ---- Ambient backdrop: the album art, heavily blurred and veiled.
        // Blur and designs only - solid and flat keep their clean opaque base, milk is its own.
        ClippingRectangle {
            // Grows and shrinks together with the box around it
            width: parent.width
            height: media.panelHeight
            Behavior on height { enabled: media.expanded; Spring { kind: "smooth" } }
            radius: Theme.islandRadius
            color: "transparent"
            visible: media.player !== null && opacity > 0 && !Theme.milk
            opacity: Theme.translucent && !Theme.clearType ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

            // Larger than the island: a blur fades out towards its own edges
            Image {
                x: -80
                y: -80
                width: parent.width + 160
                height: media.deckHeight + media.browseHeight + 160
                source: Theme.clearType ? "" : media.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                retainWhileLoading: true
                layer.enabled: !Theme.clearType
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 64
                }
                opacity: status === Image.Ready ? 0.45 : 0
                Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
            }
            // Legibility veil over the artwork
            Rectangle {
                anchors.fill: parent
                color: Theme.bg
                opacity: 0.4
            }
        }

        // ---- No player running ----
        ColumnLayout {
            visible: media.player === null
            anchors.centerIn: parent
            spacing: 12

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Settings.playerApp?.icon ?? "󰝚"
                color: Theme.textDim
                font { family: Theme.headFont; pixelSize: 40 }
            }
            Plate {
                visible: Settings.playerApp !== null
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: startLabel.implicitWidth + 28
                implicitHeight: startLabel.implicitHeight + 14
                radius: Theme.pill
                color: Theme.card
                scale: startArea.pressed ? 0.95 : 1
                Behavior on scale { Spring { kind: "press" } }
                HoverGlow {}
                Text {
                    id: startLabel
                    anchors.centerIn: parent
                    text: (media.starting ? "Starting " : "Start ") + (Settings.playerApp?.label ?? "") + (media.starting ? "…" : "")
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontBody }
                }
                MouseArea {
                    id: startArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !media.starting
                    onClicked: {
                        Quickshell.execDetached(["sh", "-c", "exec uwsm app -- " + Settings.playerApp.command]);
                        media.starting = true;
                    }
                }
            }
            Text {
                visible: Settings.playerApp === null
                Layout.alignment: Qt.AlignHCenter
                text: "Nothing is playing"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.fontBody }
            }
        }

        // ---- Player ----
        RowLayout {
            id: deck
            visible: media.player !== null
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
            height: media.deckHeight - 36
            spacing: Theme.liquid ? 44 : Theme.milk ? 28 : 22

            // Cover with crossfade on track change; it steps back a little
            // while the music rests, and comes forward again with it
            Item {
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: implicitWidth
                implicitWidth: Theme.liquid ? 276 : Theme.milk ? 216 : 196
                implicitHeight: implicitWidth
                scale: media.playing ? 1 : 0.88
                Behavior on scale { Spring { kind: "sheet" } }

                // Glass: not a square, a lens with the cover under it
                Lens { radius: width / 2 }
                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: Theme.liquid ? 11 : 0
                    radius: Theme.liquid ? width / 2 : Theme.cardRadius
                    color: Theme.surface

                    Image {
                        anchors.fill: parent
                        source: media.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                // Eyebrow: animated equalizer + source name
                RowLayout {
                    spacing: 8

                    // Three bars dance while playing, rest flat when paused
                    Equalizer {
                        implicitHeight: 14
                        playing: media.playing && media.shown
                        peaks: [9, 13, 9]
                        rise: [280, 350, 420]
                        fall: [320, 370, 420]
                    }
                    Eyebrow { text: (media.player?.identity ?? "Player").toUpperCase() }
                    Item { Layout.fillWidth: true }
                    GlyphButton {
                        visible: media.canBrowse
                        text: "󰍉  Playlists & songs"
                        active: media.browsing
                        font.pixelSize: Theme.fontCaption - 1
                        onClicked: media.browsing ? media.closeBrowse() : media.openBrowse("")
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    Layout.fillWidth: true
                    text: media.player?.trackTitle || "Nothing playing"
                    color: Theme.headline
                    font { family: Theme.headFont; pixelSize: Theme.liquid ? 62 : Theme.milk ? 42 : Theme.fontTitle; weight: Theme.milk ? Font.ExtraBold : Font.Bold }
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: media.player?.trackArtist ?? ""
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.liquid ? 26 : Theme.islandFontSize - 1 }
                    elide: Text.ElideRight
                }

                Item { Layout.fillHeight: true }

                // Milk: the times stand at the ends of the bar, and the row below has its own air
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.milk ? 10 : 0
                    spacing: 14
                    Text {
                        visible: Theme.milk
                        text: media.fmt(seek.time)
                        color: seek.dragging ? Theme.text : Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                    SeekBar {
                        id: seek
                        Layout.fillWidth: true
                        position: { media.tick; return media.player?.position ?? 0; }
                        length: media.player?.length ?? 0
                        playing: media.playing
                        able: !!media.player?.canSeek && length > 0
                        onMoved: secs => { media.player.position = secs; media.tick++; }
                    }
                    Text {
                        visible: Theme.milk
                        text: media.fmt(media.player?.length ?? 0)
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                }

                // Transport: quiet discs around a filled accent play button,
                // between the times that belong to the ends of the bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Text {
                        visible: !Theme.milk
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 70
                        text: media.fmt(seek.time)
                        color: seek.dragging ? Theme.text : Theme.textDim
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                    Item { Layout.fillWidth: true }

                    GlyphButton {
                        text: "󰒝"
                        active: media.player?.shuffle ?? false
                        onClicked: {
                            const p = media.player;
                            if (p && p.shuffleSupported) p.shuffle = !p.shuffle;
                        }
                    }
                    GlyphButton { text: "󰒮"; onClicked: media.player?.previous() }

                    Plate {
                        implicitWidth: Theme.milk ? 56 : 50
                        implicitHeight: implicitWidth
                        radius: Theme.pill
                        color: Theme.fill
                        scale: playArea.pressed ? 0.88 : (playArea.containsMouse ? 1.06 : 1)
                        Behavior on scale { Spring { kind: "press" } }

                        Morph {
                            anchors.centerIn: parent
                            text: media.playing ? "󰏤" : "󰐊"
                            color: Theme.accentFg
                            font { family: Theme.font; pixelSize: Theme.liquid ? 46 : 24 }
                        }
                        MouseArea {
                            id: playArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: media.player?.togglePlaying()
                        }
                    }

                    GlyphButton { text: "󰒭"; onClicked: media.player?.next() }
                    // Off, the whole list, this one track
                    GlyphButton {
                        readonly property int loop: media.player?.loopState ?? MprisLoopState.None
                        text: loop === MprisLoopState.Track ? "󰑘" : "󰑖"
                        active: loop !== MprisLoopState.None
                        onClicked: {
                            const p = media.player;
                            if (!p || !p.loopSupported) return;
                            p.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                                : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                        }
                    }

                    Item { Layout.fillWidth: true }
                    Text {
                        visible: !Theme.milk
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 70
                        horizontalAlignment: Text.AlignRight
                        text: media.fmt(media.player?.length ?? 0)
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                }
            }
        }

        // ---- Playlists and search ----
        Browse {
            id: browse
            anchors { left: parent.left; right: parent.right; leftMargin: 18; rightMargin: 18 }
            y: media.deckHeight
            height: media.browseHeight - 18
            player: media.player
            active: media.browsing
            enabled: media.browsing
            property real there: media.browsing ? 1 : 0
            opacity: Theme.milk ? 1 : there
            layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
            layer.effect: CodeFade { strength: browse.there; least: 0.5 }
            visible: there > 0
            Behavior on there { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }
    }
}
