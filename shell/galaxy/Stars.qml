import QtQuick
import "Mat.js" as M
Item {
    id: sky
    property int count: 14
    property real k: 1
    Repeater { model: sky.count; Rectangle { required property int index; readonly property var s: M.star(index + 1, sky.width, sky.height); x: s.x; y: s.y; width: s.s * sky.k; height: width; radius: width / 2; color: index % 5 ? "#dcecff" : "#ffe6c0"; opacity: s.o } }
}
