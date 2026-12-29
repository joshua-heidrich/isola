// =============================================================================
// What the keyboard does here, as small keycaps with a word behind each:
// the last line of islands that are driven by keys. hints: [[key, word], …]
// =============================================================================
import QtQuick
import "../theme"

Row {
    id: keys

    property var hints: []
    spacing: 18

    Repeater {
        model: keys.hints
        Row {
            id: hint
            required property var modelData
            spacing: 8
            Plate {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(24, cap.implicitWidth + 12)
                height: 22
                radius: 6
                color: Qt.rgba(Theme.textDim.r, Theme.textDim.g, Theme.textDim.b, 0.14)
                Text {
                    id: cap
                    anchors.centerIn: parent
                    text: hint.modelData[0]
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 12; bold: true }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: hint.modelData[1]
                color: Theme.textDim
                font { family: Theme.headFont; pixelSize: Theme.fontEyebrow }
            }
        }
    }
}
