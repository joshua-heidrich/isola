// Today on a parchment, sealed. Under the pointer it unrolls a little further.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property date date
    width: 60
    skyTop: "#6b4423"; skyBottom: M.wood.deep
    readonly property real top_: 8 - 1.5 * live
    readonly property real foot: 42 + 2 * live
    component Roll: Item { width: 48; height: 6
        Rectangle { x: 1; y: 4; width: 46; height: 4; color: "#50000000"; radius: 2 }
        Rectangle { x: -1; y: 1; width: 50; height: 4; radius: 2; color: M.wood.lo }
        Rectangle { x: 1.5; width: 45; height: 6; radius: 3; gradient: Gradient { GradientStop { position: 0; color: M.page.lit } GradientStop { position: 0.35; color: M.page.hi } GradientStop { position: 1; color: M.page.lo } } } }
    Layer { depth: 0.5
        Rectangle { x: 10; y: tile.top_; width: 40; height: tile.foot - tile.top_; gradient: Gradient { GradientStop { position: 0; color: M.page.mid } GradientStop { position: 0.2; color: M.page.hi } GradientStop { position: 0.8; color: M.page.lit } GradientStop { position: 1; color: M.page.lo } } }
        Text { x: 10; width: 40; y: 11; horizontalAlignment: Text.AlignHCenter; text: tile.date.toLocaleDateString(Qt.locale("en_US"), "ddd").toUpperCase(); color: "#8c2f1c"; font { family: "Isola Keep"; pixelSize: 10; weight: Font.Bold; letterSpacing: 1.2 } }
        Fig { x: 30; y: 30; text: tile.date.getDate(); size: 21; color: M.page.ink; shade: "transparent"; visible: true } }
    Layer { depth: 0.8; Roll { x: 6; y: tile.top_ - 4 } Roll { x: 6; y: tile.foot - 2 } }
    Layer { depth: 1
        Vec { x: 45; y: 39; d: "M0 -5.6C3 -6.6 6 -4 5.6 -1C7 2 4.6 5.4 1.6 5.2C-1 7 -5 5.4 -5.2 2.2C-7 -0.6 -4.4 -5 0 -5.6Z"; a: "#d2543a"; b: "#7d1f12"; y0: -6; y1: 6 }
        Vec { x: 45; y: 39; d: "M0 -3L0.9 -0.9L3 0L0.9 0.9L0 3L-0.9 0.9L-3 0L-0.9 -0.9Z"; a: "#f0977c" } }
}
