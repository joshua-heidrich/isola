// A pair of eyes. `wide` opens them (1 normal, 0 shut), `at` is where they look.
import QtQuick
import "../tiles"
Item {
    id: e
    property real gap: 9
    property real r: 4
    property real wide: 1
    property point at: Qt.point(0, 0)    // -1..1
    property real pupil: 0.46
    property color white: "white"
    property color ink: "#23110a"
    property bool red: false             // has seen too much coffee
    width: 0; height: 0
    Repeater { model: 2
        Item { required property int index; x: (index ? 1 : -1) * e.gap / 2
            Rectangle { visible: e.wide > 0.12; x: -e.r; y: -e.r * 1.15 * e.wide; width: 2 * e.r; height: 2.3 * e.r * e.wide; radius: e.r; color: e.white; antialiasing: true; border { width: 0.8; color: "#50200a00"; pixelAligned: false }
                Rectangle { x: (parent.width - width) / 2 + e.at.x * e.r * 0.45; y: (parent.height - height) / 2 + e.at.y * e.r * 0.5; width: 2 * e.r * e.pupil; height: Math.min(width, parent.height); radius: width / 2; color: e.ink; antialiasing: true
                    Rectangle { x: parent.width * 0.52; y: parent.height * 0.12; width: parent.width * 0.34; height: width; radius: width / 2; color: "white"; antialiasing: true } } }
            Vec { visible: e.red && e.wide > 0.5; d: "M" + -e.r * 0.9 + " " + -e.r * 0.3 + "L" + -e.r * 0.45 + " 0M" + e.r * 0.9 + " " + e.r * 0.4 + "L" + e.r * 0.5 + " " + e.r * 0.2; line: "#e0403a"; w: 0.7 }
            Vec { visible: e.wide <= 0.12; d: "M" + -e.r + " 0Q0 " + e.r * 0.8 + " " + e.r + " 0"; line: e.ink; w: Math.max(1.2, e.r * 0.36) } } }
}
