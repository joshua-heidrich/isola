// A duckling of the parade, about 34 high, looking to the right.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: d
    property real step: 0
    property int dir: 1
    property real size: 1
    property color ribbon: M.red
    width: 0; height: 0
    transform: Scale { xScale: d.dir * d.size; yScale: d.size }
    Rectangle { x: -11; y: -2; width: 22; height: 4; radius: 2; color: "#38000000"; antialiasing: true }
    Item { rotation: 9 * Math.sin(d.step); y: -1.6 * Math.abs(Math.cos(d.step))
        Vec { d: "M-4 -5L" + (-4 + 4 * Math.sin(d.step)) + " -1H" + (1 + 4 * Math.sin(d.step)) + "M3 -5L" + (3 - 4 * Math.sin(d.step)) + " -1H" + (8 - 4 * Math.sin(d.step)); line: M.orange; w: 2 }
        Vec { d: "M-15 -13C-13 -5 -6 -3.4 1 -3.4C9 -3.4 12 -9 10 -14C6 -18 -2 -17 -6 -14C-9 -12 -12 -12 -15 -13Z"; a: "#ffe45a"; b: "#f0a81e"; y0: -17; y1: -3 } Vec { d: "M-7 -11C-4 -6 3 -6 5 -11Q0 -14 -7 -11Z"; a: "#f2b428" }
        Rectangle { x: 1; y: -30; width: 16; height: 16; radius: 8; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ffee80" } GradientStop { position: 1; color: "#f4b82a" } } }
        Vec { d: "M15 -23C20 -25 23 -23 23 -21C22 -19 18 -18 15 -19Z"; a: "#ff9a2e"; b: "#e0641a"; y0: -24; y1: -18 } Rectangle { x: 10; y: -26; width: 3.4; height: 4; radius: 1.7; color: "#20120a"; antialiasing: true } Rectangle { x: 11.4; y: -25.4; width: 1.3; height: 1.3; radius: 0.6; color: "white" }
        Vec { d: "M4 -15L-2 -18V-11ZM4 -15L10 -18V-11Z"; a: d.ribbon } }
}
