// =============================================================================
// Date and time in the center pill: the date steps back, the time stands
// out, and its digits roll when the minute changes. A click opens the
// calendar island.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

Item {
    id: seg

    property date date
    signal clicked()

    // Same geometry as a Seg
    implicitHeight: day.implicitHeight + 20
    implicitWidth: row.implicitWidth + 32
    anchors.verticalCenter: parent.verticalCenter

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 12
        Text {
            id: day
            text: Qt.formatDateTime(seg.date, "ddd dd MMM")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
        }
        RollingText {
            text: Qt.formatDateTime(seg.date, "HH:mm")
            font: day.font
        }
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: seg.clicked() }
}
