// Bluetooth: the shield of the king it is named after, with his two runes.
import QtQuick
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    width: 56
    skyTop: "#55401f"; skyBottom: "#1d1208"
    Layer { depth: 0.6
        Item { x: 28; y: 26; rotation: 18 * tile.live; scale: 1 + 0.04 * tile.live
            Rectangle { x: -20; y: -20; width: 40; height: 40; radius: 20; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.5; color: M.gold.mid } GradientStop { position: 1; color: M.gold.lo } } }
            Repeater { model: 4; Vec { required property int index; rotation: index * 90; d: "M0 0L0 -17.4A17.4 17.4 0 0 1 17.4 0Z"; a: index % 2 ? "#e9dcbc" : "#3f78b8"; b: index % 2 ? "#cbb88c" : "#2a5688"; y0: -17; y1: 0 } }
            Vec { d: "M-6 -16.3V16.3M6 -16.3V16.3M-12 -12.6V12.6M12 -12.6V12.6"; line: "#28000000"; w: 0.8 }
            Repeater { model: 8; Item { required property int index; rotation: index * 45 + 22; Rectangle { x: -1; y: -19.4; width: 2; height: 2; radius: 1; color: M.gold.deep } } }
        }
        Item { x: 28; y: 26
            Rectangle { x: -11.5; y: -11.5; width: 23; height: 23; radius: 11.5; antialiasing: true; color: "#c0180d04" }
            Vec { d: "M-6.2 -5.2L6 5L0 10.4V-10.4L6 -5L-6.2 5.2"; line: M.gold.hi; w: 2.4 } } }
}
