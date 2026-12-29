// =============================================================================
// Media segment of the center pill. Without a song it is a bare note. While
// a player is open with one, playing or paused, it is a small
// now-playing display: the cover as a round disc inside a ring that fills with
// the track's progress, the title with the artist next to it, and three
// equalizer bars. A new track rolls in from below while the old one leaves
// upwards.
// Under the pointer it is a player: previous, play and next take the place of
// the equalizer as the end of the pill (Transport.qml), for which the end of
// the line fades out - the pill keeps its size. Paused, the cover dims and the
// equalizer lies flat. A click on the rest opens the media island.
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets
import "../../theme"
import "../../services"

Rectangle {
    id: seg

    signal clicked()

    readonly property var player: SystemState.player
    // Without the "- Remastered 2011" tail: it only pushes the name out
    readonly property string title: (player?.trackTitle ?? "")
        .replace(/\s+[-–(\[][^-–(\[]*\bremaster(ed)?\b.*$/i, "")
    readonly property string artist: player?.trackArtist ?? ""
    readonly property bool playing: SystemState.playerPlaying && title !== ""

    readonly property bool hovered: area.containsMouse || controls.over
    readonly property bool open: title !== ""
    // 0..1: how far the controls have taken over
    property real control: open && hovered ? 1 : 0
    Behavior on control { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    // Same geometry as a Seg
    radius: 999
    color: "transparent"
    anchors.verticalCenter: parent.verticalCenter
    implicitHeight: glyph.implicitHeight + 20
    implicitWidth: open ? now.width + 20 : glyph.implicitWidth + 32
    Behavior on implicitWidth { Spring { kind: "snappy" } }
    property real edge: 8        // room between this and the pill's outline (GroupPill)

    // ---- Progress: MPRIS has no position signal, so it is read once a second ----
    property real progress: 0
    function readProgress() {
        const p = player;
        progress = p && p.length > 0 ? Math.max(0, Math.min(1, p.position / p.length)) : 0;
    }
    Timer {
        interval: 1000
        running: seg.playing
        repeat: true
        triggeredOnStart: true
        onTriggered: seg.readProgress()
    }

    // ---- Track change: the lines roll over ----
    // What is on display; follows the player once the old line has left
    property string shownTitle: ""
    property string shownArtist: ""
    property real roll: 0        // -1 gone upwards, 0 in place, 1 below
    function show() { shownTitle = title; shownArtist = artist; }
    function follow() {
        if (title === "" || (title === shownTitle && artist === shownArtist)) return;
        // Out of sight: just swap, so it opens with the right track
        if (now.opacity < 0.5) show();
        else if (open) rollOver.restart();
    }
    // Title and artist arrive one after the other: take them together
    Timer { id: settle; interval: 30; onTriggered: { seg.follow(); seg.readProgress(); } }
    onTitleChanged: settle.restart()
    onArtistChanged: settle.restart()
    onOpenChanged: {
        if (open && now.opacity < 0.5) show();
        settle.restart();
    }
    Component.onCompleted: show()
    SequentialAnimation {
        id: rollOver
        NumberAnimation { target: seg; property: "roll"; to: -1; duration: Theme.animBase; easing.type: Easing.InCubic }
        ScriptAction { script: { seg.show(); seg.roll = 1; } }
        Spring { target: seg; property: "roll"; to: 0; kind: "smooth" }
    }

    // Below the buttons: everything else opens the island
    Hotspot {
        id: area
        cut: seg.control * controls.width      // the buttons have a capsule of their own
        onClicked: seg.clicked()
    }

    // Labels never spill over the pill while the width is on its way
    Item {
        anchors.fill: parent
        clip: true

        // ---- No song: the bare glyph ----
        Text {
            id: glyph
            // Centered at rest, and right where the disc appears
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: Settings.playerApp?.icon ?? "󰝚"
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
            opacity: seg.open ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }

        // ---- The display ----
        Row {
            id: now
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            opacity: seg.open ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

            // The disc: cover inside its progress ring
            Item {
                id: disc
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                scale: seg.open ? 1 : 0.6
                Behavior on scale { Spring { kind: "pop" } }
                opacity: seg.playing ? 1 : 0.55
                Behavior on opacity { NumberAnimation { duration: 2 * Theme.animSheet; easing.type: Easing.OutCubic } }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 2.5
                        strokeColor: Qt.rgba(Theme.textDim.r, Theme.textDim.g, Theme.textDim.b, 0.3)
                        fillColor: "transparent"
                        PathAngleArc { centerX: 16; centerY: 16; radiusX: 14.5; radiusY: 14.5; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeWidth: 2.5
                        strokeColor: Theme.accent
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 16; centerY: 16; radiusX: 14.5; radiusY: 14.5; startAngle: -90; sweepAngle: 360 * seg.progress }
                    }
                }
                ClippingRectangle {
                    anchors.centerIn: parent
                    width: 23
                    height: 23
                    radius: 999
                    color: Theme.surface

                    // Until the cover is there (or without one)
                    Text {
                        anchors.centerIn: parent
                        visible: cover.status !== Image.Ready
                        text: Settings.playerApp?.icon ?? "󰝚"
                        color: Theme.accent
                        font { family: Theme.font; pixelSize: 14 }
                    }
                    Image {
                        id: cover
                        anchors.fill: parent
                        source: seg.player?.trackArtUrl ?? ""
                        // Sharp at this size, up to a 2x display scale
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        retainWhileLoading: true
                        mipmap: true
                    }
                }
            }

            // Title and artist share one budget, so a long name cannot blow up
            // the pill (and the islands, which are never narrower than it). The
            // title goes first; the artist takes what is left, or steps aside
            Item {
                id: lines
                readonly property real budget: 300
                readonly property real artistRoom: budget - titleText.width - 8
                anchors.verticalCenter: parent.verticalCenter
                readonly property real natural: titleText.width + (artistText.visible ? artistText.width + 8 : 0)
                // The buttons need more room than the equalizer had (they reach
                // on to the pill's edge); a very short line gives the pill a
                // little width instead
                readonly property real wanted: controls.width - eq.width - 26
                readonly property real taken: seg.control * wanted
                width: natural + seg.control * Math.max(0, wanted + 50 - natural)
                height: titleText.implicitHeight
                opacity: 1 - Math.abs(seg.roll)
                layer.enabled: seg.control > 0
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: fade
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
                Item {
                    id: fade
                    anchors.fill: parent
                    visible: false
                    layer.enabled: seg.control > 0
                    Rectangle {
                        height: parent.height
                        width: parent.width - lines.taken
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#ffffffff" }
                            GradientStop { position: Math.max(0.01, 1 - 34 * seg.control / Math.max(35, lines.width - lines.taken)); color: "#ffffffff" }
                            GradientStop { position: 1; color: seg.control > 0 && lines.natural > lines.width - lines.taken ? "#00ffffff" : "#ffffffff" }
                        }
                    }
                }

                Text {
                    id: titleText
                    y: seg.roll * 14
                    width: Math.min(implicitWidth, 220)
                    text: seg.shownTitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                }
                Text {
                    id: artistText
                    visible: text !== "" && (implicitWidth <= lines.artistRoom || lines.artistRoom >= 70)
                    x: titleText.width + 8
                    y: titleText.y
                    width: Math.min(implicitWidth, lines.artistRoom)
                    text: seg.shownArtist
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1 }
                }
            }

            // Equalizer
            Row {
                id: eq
                anchors.verticalCenter: parent.verticalCenter
                opacity: 1 - seg.control
                spacing: 2.5
                height: 16
                Repeater {
                    model: 3
                    Rectangle {
                        id: bar
                        required property int index
                        anchors.bottom: parent.bottom
                        width: 3
                        height: 4
                        radius: 1.5
                        color: Theme.accent
                        SequentialAnimation on height {
                            running: seg.playing
                            onStopped: bar.height = 4
                            loops: Animation.Infinite
                            NumberAnimation { to: bar.index === 1 ? 15 : 11; duration: 300 + bar.index * 70; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 4; duration: 340 + bar.index * 50; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }
        }
    }

    // ---- The controls, up to the pill's own edge ----
    Transport {
        id: controls
        anchors { right: parent.right; rightMargin: -seg.edge; top: parent.top; bottom: parent.bottom }
        playing: seg.playing
        opacity: seg.control
        visible: seg.control > 0
        onPrevious: seg.player?.previous()
        onToggled: seg.player?.togglePlaying()
        onNext: seg.player?.next()
    }
}
