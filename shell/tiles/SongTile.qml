// The song: its sleeve with the record half out. The record turns while it
// plays; awake it slides out further and the controls come in.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property string title
    property string artist
    property string cover
    readonly property bool open: title !== ""
    // What is on display. A new song: the record slips into the sleeve, the
    // sleeve turns over to the new cover, the record comes out again
    property string shownTitle
    property string shownArtist
    property string shownCover
    property real tuck: 0
    property real turn: 0
    function show() { shownTitle = title; shownArtist = artist; shownCover = cover; }
    function follow() {
        if (title === shownTitle && artist === shownArtist) { shownCover = cover; return; }
        if (title === "") return;                // stays until the tile has closed
        if (shownTitle === "") show(); else change.restart();
    }
    Timer { id: settle; interval: 60; onTriggered: tile.follow() }     // title, artist and cover come one by one
    onTitleChanged: settle.restart()
    onArtistChanged: settle.restart()
    onCoverChanged: settle.restart()
    Component.onCompleted: show()
    SequentialAnimation { id: change
        ParallelAnimation {
            NumberAnimation { target: tile; property: "tuck"; to: 1; duration: 240; easing.type: Easing.InOutCubic }
            SequentialAnimation { PauseAnimation { duration: 130 } NumberAnimation { target: tile; property: "turn"; to: 90; duration: 170; easing.type: Easing.InQuad } } }
        ScriptAction { script: { tile.show(); tile.turn = -90; } }
        NumberAnimation { target: tile; property: "turn"; to: 0; duration: 260; easing.type: Easing.OutBack }
        Spring { target: tile; property: "tuck"; to: 0; kind: "smooth" } }
    // How far the record is out: a paused one rests in its sleeve
    property real out: playing ? 1 : 0.3
    Behavior on out { Spring { kind: "smooth" } }
    property bool playing: true
    property real progress: 0
    signal previous(); signal toggled(); signal next()
    property real textRoom: 178
    property var rows: [7, 26]           // where title and artist stand
    width: open ? 76 + Math.max(110, Math.min(textRoom, Math.max(t1.implicitWidth, t2.implicitWidth))) + 16 : 74
    Behavior on width { Spring { kind: "snappy" } }
    readonly property real reach: open ? live : 0        // of the controls
    Spin { id: spin; speed: tile.playing ? 60 : 0; inertia: 1.2 }
    component Art: Item {
        id: art
        ClippingRectangle { anchors.fill: parent; radius: art.width > 30 ? 8 : width / 2; color: tile.t.mid
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: tile.t.glow } GradientStop { position: 1; color: tile.t.mid } } }
            Rectangle { x: art.width * 0.28; y: art.width * 0.2; width: art.width * 0.44; height: width; radius: width / 2; color: tile.t.ink }
            Vec { d: "M-4 34C8 24 30 24 48 34V48H-4Z"; a: tile.t.lo; b: tile.t.deep; y0: 24; y1: 44; visible: art.width > 30 }
            Image { anchors.fill: parent; source: tile.shownCover; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true } }
    }
    Layer {
        depth: 0.1
        Item {
            x: 6 + (19 + 9 * tile.reach) * tile.out * (1 - tile.tuck); y: 5; width: 42; height: 42
            rotation: tile.dress.disc ? 0 : spin.angle
            Loader { active: !!tile.dress.disc; sourceComponent: tile.dress.disc ?? null; onLoaded: { item.tile = tile; item.angle = Qt.binding(() => spin.angle); } }
            Rectangle { anchors.fill: parent; radius: 21; color: "#0d0b10"; visible: !tile.dress.disc }
            Repeater { model: tile.dress.disc ? 0 : 5; Rectangle { required property int index; anchors.centerIn: parent; width: 39 - index * 4.4; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, index % 2 ? 0.07 : 0.14) } }
            Vec { visible: !tile.dress.disc; d: "M21 21L10 3.5A21 21 0 0 1 19 0.5ZM21 21L32 38.5A21 21 0 0 1 23 41.5Z"; a: Qt.rgba(1, 1, 1, 0.16) }
            Art { visible: !tile.dress.disc; anchors.centerIn: parent; width: 15; height: 15 }
            Rectangle { anchors.centerIn: parent; width: 17; height: 17; radius: 8.5; visible: !tile.dress.disc; color: "transparent"; border.width: 2; border.color: "#0d0b10"; antialiasing: true }
            Rectangle { anchors.centerIn: parent; width: 2.6; height: 2.6; radius: 1.3; visible: !tile.dress.disc; color: "#0d0b10" }
        }
    }
    Layer {
        depth: 0.6
        Item { width: 54; height: 52
            transform: Rotation { origin.x: 27; origin.y: 26; axis { x: 0; y: 1; z: 0 } angle: tile.turn }
            Rectangle { x: 9; y: 6; width: 41; height: 41; radius: 8; color: "black"; opacity: 0.35 }
            Art { x: 6; y: 5; width: 42; height: 42 }
            Vec { d: "M14 5.7H40"; line: Qt.rgba(1, 1, 1, 0.4); w: 1 } }
    }
    Layer {
        depth: 0.8
        Item { x: 76 + 8 * tile.reach; y: -10 * tile.tuck; width: Math.max(0, tile.width - 90); height: 52
            opacity: tile.open ? 1 - tile.tuck : 0; Behavior on opacity { enabled: !change.running; NumberAnimation { duration: 180 } }
            Text { id: t1; y: tile.rows[0]; width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight; text: tile.shownTitle; textFormat: Text.PlainText; color: tile.t.ink; font { family: Theme.font; pixelSize: 16; weight: Font.ExtraBold } opacity: Math.max(0, 1 - 1.8 * tile.reach) }
            Text { id: t2; y: tile.rows[1]; width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight; text: tile.shownArtist; textFormat: Text.PlainText; color: tile.t.sub; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } opacity: Math.max(0, 1 - 2.2 * tile.reach) } }
    }
    // Controls: they rise in one after the other
    Item {
        anchors.fill: parent
        Repeater {
            model: [["M12 -8V8L1 0ZM0 -8V8L-11 0Z", -1], ["", 0], ["M-12 -8V8L-1 0ZM0 -8V8L11 0Z", 1]]
            Item {
                id: key
                required property var modelData; required property int index
                readonly property real inn: Math.max(0, Math.min(1, tile.reach * 1.6 - index * 0.22))
                x: 86 + (tile.width - 96) * (index + 0.5) / 3; y: 24 + 14 * (1 - inn)
                opacity: inn; visible: opacity > 0
                
                Rectangle { x: -19; y: -18; width: 38; height: 36; radius: Theme.corner(12); color: tile.t.glow; opacity: kh.hovered ? 0.95 : 0; scale: kh.hovered ? 1 : 0.7; Behavior on opacity { NumberAnimation { duration: 160 } } Behavior on scale { Spring { kind: "pop" } } }
                Item { width: 0; height: 0; scale: 0.92
                    Vec { visible: key.index !== 1; d: key.modelData[0] || "M0 0"; a: kh.hovered ? tile.t.deep : tile.t.ink }
                    Vec { visible: key.index === 1; opacity: tile.playing ? 1 : 0; d: "M-8 -9H-2.5V9H-8ZM2.5 -9H8V9H2.5Z"; a: kh.hovered ? tile.t.deep : tile.t.ink; Behavior on opacity { NumberAnimation { duration: 160 } } }
                    Vec { visible: key.index === 1; opacity: tile.playing ? 0 : 1; d: "M-6 -10L10 0L-6 10Z"; a: kh.hovered ? tile.t.deep : tile.t.ink; Behavior on opacity { NumberAnimation { duration: 160 } } } }
                HoverHandler { id: kh; parent: ka }
                MouseArea { id: ka; hoverEnabled: true; x: -19; y: -18; width: 38; height: 36; enabled: key.inn > 0.6; onClicked: key.index === 0 ? tile.previous() : key.index === 1 ? tile.toggled() : tile.next() }
            }
        }
    }
    // Progress, along the foot
    Rectangle { visible: tile.open; x: 76; y: 44; width: Math.max(0, tile.width - 90); height: 2.6; radius: 1.3; color: Tones.alpha(tile.t.hi, 0.28)
        Rectangle { width: parent.width * tile.progress; height: parent.height; radius: 1.3; color: tile.t.glow; Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } } }
}
