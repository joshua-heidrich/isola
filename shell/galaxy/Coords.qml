// Today as coordinates in the galaxy: month and day.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property date date
    width: 76; skyTop: "#0c1424"; skyBottom: "#1c2a4a"
    Spin { id: spin; speed: tile.hovered ? 26 : 0; inertia: 1 }
    Layer { depth: -0.7; Stars { anchors.fill: parent; count: 12 } }
    Layer { depth: 0
        Item { x: 38; y: 27; rotation: -18
            Item { transform: Scale { yScale: 0.46 }
                Glow { r: 34; color: "#a9b8ff"; core: 0.5 }
                Item { rotation: spin.angle
                    Repeater { model: 2; Item { required property int index; rotation: index * 180
                        Vec { d: "M4 0C6 -14 -14 -20 -26 -6C-36 8 -20 32 6 32C-12 28 -24 12 -18 0C-12 -10 0 -10 4 0Z"; a: "#c8d8ff"; b: "#406aa0e8"; y0: -20; y1: 32; opacity: 0.8 }
                        Repeater { model: 9; Rectangle { required property int index; readonly property real u: 0.5 + index * 0.36; x: -(8 + 6.4 * u) * Math.cos(u * 1.3); y: (8 + 6.4 * u) * Math.sin(u * 1.3); width: index % 3 ? 1.6 : 2.4; height: width; radius: 2; color: index % 2 ? "#ffe2b8" : "#ffffff"; opacity: 0.9 } } } } } }
            Glow { r: 11; color: "#fff2d8"; core: 1 } } }
    Layer { depth: 1
        Text { width: 76; y: 6; horizontalAlignment: Text.AlignHCenter; visible: !tile.bare; text: tile.date.toLocaleDateString(Qt.locale("en_US"), "ddd").toUpperCase(); color: M.beam.lit; font { family: "DejaVu Sans Condensed"; pixelSize: 10; weight: Font.Bold; letterSpacing: 1.6 } }
        Fig { x: 38; y: 30; size: 18; text: "[" + (tile.date.getMonth() + 1) + ":" + tile.date.getDate() + "]" } }
}
