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

    Item {
        implicitWidth: row.implicitWidth + 2 * row.x
        implicitHeight: row.implicitHeight + 20
        anchors.verticalCenter: parent.verticalCenter

        TextMetrics { id: twoDigits; font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true } text: "00%" }

        Row {
            id: row
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16

            Repeater {
                id: stats
                model: [["󰻠", "cpu"], ["󰍛", "mem"], ["󰢮", "gpu"]]
                delegate: Row {
                    id: stat
                    required property var modelData
                    readonly property int load: SystemState[modelData[1]]
                    // Green up to 40 %, yellow around 60, orange 75, red from 95
                    property color tone: Theme.level((load - 40) / 55)
                    Behavior on tone { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    anchors.verticalCenter: parent.verticalCenter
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
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.leftMargin: -8      // up to the pill's edges
            anchors.rightMargin: -8
            hoverEnabled: true
            // The nearest value: the gaps between them belong to one as well
            onClicked: mouse => {
                const x = mapToItem(row, mouse.x, 0).x + row.spacing / 2;
                let hit = 0;
                for (let i = 1; i < stats.count; i++) if (x >= stats.itemAt(i).x) hit = i;
                pill.clicked(stats.model[hit][1]);
            }
        }
    }
}
