// In place of data that could not be loaded and is not known from before:
// says plainly that something is missing, and tries again on a click.
import QtQuick
import QtQuick.Layouts
import "../theme"

Plate {
    id: card

    property string title: ""
    property string detail: ""
    property string icon: "󰤮"
    property string action: "Try again"
    signal retry()

    readonly property color warn: Theme.level(0.6)

    implicitHeight: row.implicitHeight + 32
    radius: Theme.corner(20)
    color: Qt.rgba(warn.r, warn.g, warn.b, 0.12)

    RowLayout {
        id: row
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 18; rightMargin: 14 }
        spacing: 14
        Text { text: card.icon; color: card.warn; font { family: Theme.font; pixelSize: 26 } }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: card.title
                color: Theme.text
                wrapMode: Text.WordWrap
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.detail
                color: Theme.textDim
                wrapMode: Text.WordWrap
                font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
            }
        }
        Plate {
            visible: card.action !== ""
            implicitWidth: label.implicitWidth + 28
            implicitHeight: 38
            radius: Theme.pill
            color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
            Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            scale: area.pressed ? 0.95 : 1
            Behavior on scale { Spring { kind: "press" } }
            HoverGlow {}
            Text { id: label; anchors.centerIn: parent; text: card.action; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true } }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.retry() }
        }
    }
}
