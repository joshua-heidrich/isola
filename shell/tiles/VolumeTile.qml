// The volume, while a key changes it: a loudspeaker and a scale that is lit
// as far as it is turned up.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property real level: 0
    property bool muted: false
    property real shown: muted ? 0 : level
    Behavior on shown { Spring { kind: "snappy" } }
    property real kick: 0
    onLevelChanged: beat.restart()
    SequentialAnimation { id: beat
        NumberAnimation { target: tile; property: "kick"; to: 1; duration: 60; easing.type: Easing.OutQuad }
        NumberAnimation { target: tile; property: "kick"; to: 0; duration: 320; easing.type: Easing.OutCubic } }
    clickable: false
    Layer {
        depth: 0.4
        Rectangle { x: -4; y: -1; width: 54; height: 54; radius: 27; gradient: Gradient { GradientStop { position: 0; color: tile.t.hi } GradientStop { position: 1; color: tile.t.lo } } }
        Rectangle { x: -0.5; y: 2.5; width: 47; height: 47; radius: 23.5; color: tile.t.deep }
        Item { x: 23; y: 26; scale: 1 + 0.07 * tile.kick
            Rectangle { x: -20; y: -20; width: 40; height: 40; radius: 20; gradient: Gradient { GradientStop { position: 0; color: tile.t.lo } GradientStop { position: 1; color: tile.t.mid } } }
            Rectangle { x: -14; y: -14; width: 28; height: 28; radius: 14; gradient: Gradient { GradientStop { position: 0; color: tile.t.deep } GradientStop { position: 1; color: tile.t.lo } } }
            Rectangle { x: -7; y: -7; width: 14; height: 14; radius: 7; gradient: Gradient { GradientStop { position: 0; color: tile.t.glow } GradientStop { position: 1; color: tile.t.mid } } } }
    }
    Item {
        id: scale_
        x: 62; width: tile.width - x - 58; height: 52
        readonly property int n: Math.max(1, Math.floor(width / 7.5))
        Repeater { model: scale_.n
            Rectangle { required property int index
                readonly property real lit: Math.max(0, Math.min(1, tile.shown * scale_.n - index))
                x: index * scale_.width / scale_.n; width: 4; radius: 2
                height: 8 + 20 * index / scale_.n + 4 * lit; y: 26 - height / 2
                color: Qt.tint(Tones.alpha(tile.t.hi, 0.28), Tones.alpha(tile.t.glow, lit)) } }
    }
    Num { x: tile.width - 32; y: 26; text: Math.round(tile.level * 100); color: tile.muted ? tile.t.sub : tile.t.ink; opacity: tile.muted ? 0.5 : 1 }
    Vec { visible: tile.muted; d: "M7 42L39 10"; line: tile.t.glow; w: 4 }
}
