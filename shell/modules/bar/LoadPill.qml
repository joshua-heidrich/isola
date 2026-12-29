// =============================================================================
// Load pill: CPU, memory and GPU, each colored by how busy it is (green to
// red, Theme.level). A click opens the Activity sheet on the value under the
// pointer.
// =============================================================================
import QtQuick
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: pill

    signal clicked(string vital)       // cpu | mem | gpu

    TextMetrics { id: twoDigits; font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true } text: "00%" }

    Repeater {
        model: [["󰻠", "cpu"], ["󰍛", "mem"], ["󰢮", "gpu"]]
        delegate: Item {
            id: stat
            required property var modelData
            readonly property int load: SystemState[modelData[1]]
            // Green up to 40 %, yellow around 60, orange 75, red from 95
            property color tone: Theme.level((load - 40) / 55)
            Behavior on tone { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }

            implicitWidth: row.implicitWidth + 18
            implicitHeight: row.implicitHeight + 20
            anchors.verticalCenter: parent.verticalCenter

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 7
                Text {
                    id: statIcon
                    text: stat.modelData[0]
                    color: stat.tone
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                }
                // Always room for two digits: the pill (and everything
                // left of it) stands still while the numbers change
                Text {
                    width: Math.max(implicitWidth, twoDigits.advanceWidth)
                    text: stat.load + "%"
                    color: stat.tone
                    font: statIcon.font
                }
            }
            Hotspot { onClicked: pill.clicked(stat.modelData[1]) }
        }
    }
}
