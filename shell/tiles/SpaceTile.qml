// A workspace: the active one is lit.
import QtQuick
import "../theme"
import "Tones.js" as Tones
Tile {
    id: tile
    property int number: 1
    property string icon: ""             // of the app that lives here
    property bool ai: false
    property bool active: false
    width: active ? 64 : 46
    Behavior on width { Spring { kind: "pop" } }
    property real on: active ? 1 : 0
    Behavior on on { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    skyTop: Qt.tint(t.top, Tones.alpha(t.glow, on))
    skyBottom: Qt.tint(t.bottom, Tones.alpha(t.hi, on))
    readonly property color ink: Qt.tint(icon === "" && !ai ? t.sub : t.glow, Tones.alpha(Theme.lightBase ? Qt.color("white") : t.deep, on))
    Layer { depth: 0.8; visible: tile.icon !== ""
        Text { x: (tile.width - width) / 2; y: 1 - 1.5 * tile.live; height: 52; verticalAlignment: Text.AlignVCenter; text: tile.icon; color: tile.ink; scale: 1 + 0.06 * tile.live; font { family: Theme.font; pixelSize: 31 } } }
    Layer { depth: 0.8; visible: tile.ai
        Repeater { model: [[-3, 2, 14], [11.5, -10, 6], [9.5, 13.5, 4.5]]
            Vec { required property var modelData; required property int index
                readonly property real r: modelData[2] * (1 + (index ? 0.45 : 0.1) * tile.live)
                x: tile.width / 2 + modelData[0]; y: 26 + modelData[1]; rotation: (index ? 90 : 0) * tile.live
                d: "M0 " + -r + "Q" + r * 0.17 + " " + -r * 0.17 + " " + r + " 0Q" + r * 0.17 + " " + r * 0.17 + " 0 " + r + "Q" + -r * 0.17 + " " + r * 0.17 + " " + -r + " 0Q" + -r * 0.17 + " " + -r * 0.17 + " 0 " + -r + "Z"; a: tile.ink } } }
    Layer { depth: 0.8; visible: tile.icon === "" && !tile.ai; Num { x: tile.width / 2; y: 26; text: tile.number; size: 21; color: tile.ink; shade: Qt.rgba(0, 0, 0, Theme.lightBase ? 0 : 0.3 * (1 - tile.on)) } }
}
