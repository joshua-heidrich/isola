// =============================================================================
// Media scene: the cover rolls out of the bar and becomes a lens as high as the
// desk, the song beside it, the seek thread under that. Typing, or the
// magnifier, brings playlists and the search in the place of the title.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import "../theme"
import "../liquid"
import "../modules"
import "../modules/media"
import "../services"

Scene {
    id: s
    readonly property var d: panel
    readonly property var p: d.player
    readonly property bool song: SystemState.playerTitle !== ""
    readonly property real side: 0.075 * w
    readonly property real textX: hero.x + hero.width + 0.055 * w
    readonly property real textW: w - side - textX

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Escape) { if (d.browsing) { d.closeBrowse(); s.forceActiveFocus(); } else d.close(); }
        else if (ev.key === Qt.Key_Space && p && !d.browsing) p.togglePlaying();
        else if (d.canBrowse && !d.browsing && /^[^\s\x00-\x1f\x7f]$/.test(ev.text) && !(ev.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) d.openBrowse(ev.text);
        else return;
        ev.accepted = true;
    }

    // ---- The cover ----
    Flight {
        id: hero
        x: s.side; y: 360
        width: 1000; height: 1000
        visible: s.song
        Item {
            id: record
            anchors.fill: parent
            property real rest: s.d.playing ? 1 : 0.94
            scale: rest
            Behavior on scale { Spring { kind: "float" } }
            ClippingRectangle {
                anchors { fill: parent; margins: 62 }
                radius: width / 2
                color: "transparent"
                Image {
                    id: art
                    anchors.fill: parent
                    source: s.p?.trackArtUrl ?? ""
                    sourceSize: Qt.size(1400, 1400)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; retainWhileLoading: true; mipmap: true
                    // A new cover comes closer out of the depth
                    onSourceChanged: arrive.restart()
                    NumberAnimation { id: arrive; target: art; property: "scale"; from: 1.25; to: 1; duration: 900; easing.type: Easing.OutCubic }
                }
            }
            Lens { rim: 46; radius: width / 2 }
        }
        MouseArea { anchors.fill: parent; onClicked: s.p?.togglePlaying(); cursorShape: Qt.PointingHandCursor }
    }

    // ---- The song ----
    Rise {
        present: s.song && !s.d.browsing
        x: s.textX; y: 470; width: s.textW; height: titles.height
        depth: 1.4
        Column {
            id: titles
            width: parent.width
            spacing: 22
            Word {
                width: parent.width
                text: SystemState.playerTitle
                size: implicitLines > 20 ? 110 : 158
                readonly property int implicitLines: text.length
                wrapMode: Text.Wrap; maximumLineCount: 2
                lineHeight: 0.92
            }
            Word { width: parent.width; text: s.p?.trackArtist ?? ""; size: 76; dim: true }
            Word { width: parent.width; visible: text !== "" && text !== SystemState.playerTitle; text: s.p?.trackAlbum ?? ""; size: 40; dim: true }
        }
    }
    Item {
        id: deck
        x: s.textX; width: s.textW; height: 330
        y: s.d.browsing ? 1330 : 1010
        Behavior on y { Spring { kind: "float" } }
        visible: s.song
        Rise {
            width: parent.width; height: 120
            SeekBar {
                id: seek
                width: parent.width
                mag: 2.8
                position: { s.d.tick; return s.p?.position ?? 0; }
                length: s.p?.length ?? 0
                playing: s.d.playing
                able: !!s.p?.canSeek && length > 0
                onMoved: secs => { s.p.position = secs; s.d.tick++; }
            }
            Word { y: 78; text: s.d.fmt(seek.time); size: 36; dim: !seek.dragging }
            Word { y: 78; anchors.right: parent.right; text: s.d.fmt(s.p?.length ?? 0); size: 36; dim: true }
        }
        Rise {
            y: 120; width: parent.width; height: 170
            depth: 1.3
            Row {
                id: keys
                anchors.centerIn: parent
                spacing: 0.032 * s.w
                component Key: Sign { size: 116; anchors.verticalCenter: parent.verticalCenter }
                Key { size: 62; glyph: "󰒝"; on: s.p?.shuffle ?? false; onClicked: if (s.p?.shuffleSupported) s.p.shuffle = !s.p.shuffle }
                Key { glyph: "󰒮"; onClicked: s.p?.previous() }
                Key { size: 176; glyph: s.d.playing ? "󰏤" : "󰐊"; onClicked: s.p?.togglePlaying() }
                Key { glyph: "󰒭"; onClicked: s.p?.next() }
                Key {
                    readonly property int loop: s.p?.loopState ?? MprisLoopState.None
                    size: 62
                    glyph: loop === MprisLoopState.Track ? "󰑘" : "󰑖"
                    on: loop !== MprisLoopState.None
                    onClicked: if (s.p?.loopSupported) s.p.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }
            }
        }
    }

    // ---- Playlists and search ----
    Rise {
        present: s.d.canBrowse
        x: s.w - s.side - width; y: 200; width: 62; height: 80
        Sign { glyph: s.d.browsing ? "󰅖" : "󰍉"; size: 62; onClicked: { if (s.d.browsing) { s.d.closeBrowse(); s.forceActiveFocus(); } else s.d.openBrowse(""); } }
    }
    Rise {
        present: s.d.browsing
        x: s.textX; y: 190; width: s.textW - 110; height: 1080
        Browse {
            id: browse
            readonly property real up: 1.75
            width: parent.width / up; height: parent.height / up
            scale: up; transformOrigin: Item.TopLeft
            player: s.p
            active: s.d.browsing
            enabled: active
            Component.onCompleted: s.d.stageBrowse = browse
            Component.onDestruction: if (s.d) s.d.stageBrowse = null
        }
    }

    // ---- Nothing plays ----
    Rise {
        present: !s.song
        x: s.side; y: 560; width: s.w - 2 * s.side; height: 520
        Column {
            spacing: 60
            Word { text: s.p ? "Nothing plays" : s.d.starting ? "Starting " + (Settings.playerApp?.label ?? "") : "Silence"; size: 230 }
            Sign {
                visible: !s.p && Settings.playerApp !== null && !s.d.starting
                glyph: Settings.playerApp?.icon ?? "󰝚"; size: 150; label: "Start " + (Settings.playerApp?.label ?? ""); labelSize: 40
                onClicked: { Quickshell.execDetached(["sh", "-c", "exec uwsm app -- " + Settings.playerApp.command]); s.d.starting = true; }
            }
        }
    }
}
