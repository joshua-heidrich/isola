// Today's leaf of a tear-off calendar.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property date date
    width: 58
    readonly property bool dark: !Theme.lightBase
    component Leaf: Item {
        id: leaf
        property date day
        width: 46; height: 44
        Rectangle { anchors.fill: parent; radius: 8; gradient: Gradient { GradientStop { position: 0; color: tile.dark ? tile.t.ink : "white" } GradientStop { position: 1; color: Qt.tint(tile.dark ? tile.t.ink : "white", Tones.alpha(tile.t.hi, 0.35)) } } }
        Vec { d: "M8 0H38a8 8 0 0 1 8 8V14H0V8a8 8 0 0 1 8 -8Z"; a: tile.t.hi; b: tile.t.mid; y0: 0; y1: 14 }
        Text { x: 0; width: 46; y: 0.5; height: 14; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: leaf.day.toLocaleDateString(Qt.locale(), "ddd").replace(".", "").toUpperCase(); color: "white"; font { family: Theme.font; pixelSize: 10; weight: Font.ExtraBold; letterSpacing: 1.2 } }
        Text { x: 0; width: 46; y: 14; height: 30; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: leaf.day.getDate(); color: tile.dark ? tile.t.bottom : tile.t.ink; font { family: Theme.font; pixelSize: 23; weight: Font.ExtraBold; letterSpacing: -0.5 } }
    }
    // The leaf hangs from its rings: brushed by the pointer it lifts off the
    // block and swings out
    property real lift: hovered ? 7 : 0
    Behavior on lift { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    property real swing: 0
    onHoveredChanged: if (hovered) sway.restart()
    SequentialAnimation { id: sway
        NumberAnimation { target: tile; property: "swing"; to: 34; duration: 190; easing.type: Easing.OutSine }
        NumberAnimation { target: tile; property: "swing"; to: -5; duration: 300; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: "swing"; to: 9; duration: 280; easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: "swing"; to: 0; duration: 320; easing.type: Easing.InOutSine } }
    readonly property real angle: Math.max(0, lift + swing)
    Layer { depth: 0.2
        Rectangle { x: 9; y: 9; width: 40; height: 41; radius: 8; color: tile.t.mid; opacity: 0.8 }
        Rectangle { x: 6; y: 5; width: 46; height: 44; radius: 8; color: Qt.tint(tile.dark ? tile.t.ink : "white", Tones.alpha(tile.t.mid, 0.45)) }
        Rectangle { x: 6; y: 46 - 0.35 * tile.angle; width: 46; height: 3 + 0.35 * tile.angle; radius: 3; color: tile.t.deep; opacity: Math.min(0.3, tile.angle / 40) } }
    Layer { depth: 0.6
        Leaf { x: 6; y: 4; day: tile.date
            transform: Rotation { origin.x: 23; origin.y: 1; axis { x: 1; y: 0; z: 0 } angle: tile.angle } } }
    // Rings of the binding
    Layer { depth: 0.9
        Repeater { model: [18, 36]; Rectangle { required property int modelData; x: modelData; y: 1; width: 4; height: 8; radius: 2; gradient: Gradient { GradientStop { position: 0; color: tile.t.ink } GradientStop { position: 1; color: tile.t.sub } } } } }
}
