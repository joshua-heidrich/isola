// The day, balanced on a nose.
import QtQuick
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property date date
    width: 76; paint: "#0f9c9a"; bx: 52; by: 20
    readonly property real sway: Math.sin(time * 4.2) * live
    readonly property real hop: Math.abs(Math.sin(time * 6.4)) * 5 * live
    Layer { depth: 0
        Vec { d: "M4 47H54L58 56H0Z"; a: M.red; b: M.velvet.lo; y0: 47; y1: 54 } Repeater { model: 5; Vec { required property int index; x: 8 + index * 10.6; y: 50; d: M.star(1.8, 0.45); a: M.gold } } }
    Layer { depth: 0.5
        Item { y: 1.4; transform: Rotation { origin.x: 22; origin.y: 48; angle: 5 * tile.sway }
            Vec { d: "M2 41C-1 37 0 32 5 32C6 35 9 38 13 40C20 38 25 38 28 36C31 34 33 30.6 37 29.6C42 28.4 47 30 48.4 33C49.4 35.6 46 37.8 42.6 38.6C39.6 40 40 44 42.6 48H10C6 47.6 3.4 44.6 2 41Z"; a: "#8fa3c0"; b: "#38465f"; y0: 29; y1: 48 }
            Vec { d: "M30 39C28 43 29 46 31 48H42.6C40 44 39.6 40.4 42 38.8C38 37.6 33 37 30 39Z"; a: "#dfe6f2"; b: "#93a2ba"; y0: 38; y1: 48 }
            Vec { d: "M24 42C20 " + (45 - 4 * tile.sway) + " 17 " + (48 - 6 * Math.abs(tile.sway)) + " 14 " + (49 - 7 * Math.abs(tile.sway)) + "C19 50 26 49 29 44Z"; a: "#5a6b88"; b: "#2b3850"; y0: 42; y1: 50 }
            Rectangle { x: 45.4; y: 29.4; width: 4.6; height: 4; radius: 2; color: "#1a2233"; antialiasing: true }
            Eyes { x: 40.4; y: 33; gap: 0.1; r: 1.9; pupil: 0.72; at: Qt.point(0.5, -1) }
            Vec { d: "M45 35.6L52 38M45 36.4L50 40.4"; line: "#d0e0f0"; w: 0.6 } } }
    Layer { depth: 1
        Item { x: 50.5 + 4.6 * tile.sway; y: 20.6 - tile.hop; scale: 0.94; readonly property real r: 15.4
            Rectangle { x: -15.4; y: -15.4; width: 30.8; height: 30.8; radius: 15.4; color: "#fff6e4"; antialiasing: true }
            Item { rotation: tile.time * 150 - 12
                Repeater { model: 3; Vec { required property int index; rotation: index * 120; d: "M0 0C5 -4 9 -9 7.7 -13.3A15.4 15.4 0 0 0 -7.7 -13.3C-4 -9 0 -5 0 0Z"; a: [M.red, M.blue, M.gold][index] } } }
            Vec { d: "M-15.4 0A15.4 15.4 0 0 0 15.4 0C15.4 6 9 12 0 12C-9 12 -15.4 6 -15.4 0Z"; a: "#26000000" }
            Vec { d: "M-10 -7.4Q-6.4 -12.4 -1 -12.4"; line: "#b0ffffff"; w: 1.8 }
            Rectangle { x: -15.4; y: -15.4; width: 30.8; height: 30.8; radius: 15.4; color: "transparent"; antialiasing: true; border { width: 1; color: "#80300818" } }
            Fig { visible: !tile.bare; text: tile.date.getDate(); size: 21 } }
        Text { visible: !tile.bare; x: 7; y: 7.4; text: tile.date.toLocaleDateString(Qt.locale("en_US"), "ddd").toUpperCase(); color: "white"; style: Text.Outline; styleColor: "#063c40"; font { family: "Isola Circus"; pixelSize: 13; weight: Font.Bold; letterSpacing: 0.6 } } }
}
