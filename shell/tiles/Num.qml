// The number on an object. Digits roll when they change.
import QtQuick
import "../theme"
import "../modules"
Item {
    id: n
    property string text
    property color color
    property real size: 21
    property color shade: Qt.rgba(0, 0, 0, Theme.lightBase && !Theme.skin.tile?.dark ? 0 : 0.35)
    width: 0; height: 0
    visible: !(parent?.tile?.bare ?? false)
    RollingText { anchors.centerIn: parent; anchors.verticalCenterOffset: 1.5; text: n.text; color: n.shade; font: front.font }
    RollingText { id: front; anchors.centerIn: parent; text: n.text; color: n.color; font { family: Theme.skin.tile?.font ?? Theme.font; pixelSize: n.text.length > 2 ? n.size * 0.84 : n.size; weight: Font.ExtraBold; letterSpacing: -0.5 } }
}
