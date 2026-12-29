// A fact in a detail page, not a button: disc, label, a quiet note.
import QtQuick
import QtQuick.Layouts
import "../../theme"

RowLayout {
    id: info

    property string icon: ""
    property string label: ""
    property string note: ""
    property bool on: false

    Layout.fillWidth: true
    Layout.leftMargin: 14
    Layout.rightMargin: 18
    Layout.preferredHeight: 62
    spacing: 12

    IconDisc { icon: info.icon; on: info.on }
    Text {
        Layout.fillWidth: true
        text: info.label
        color: Theme.text
        elide: Text.ElideRight
        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
    }
    Text {
        text: info.note
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
    }
}
