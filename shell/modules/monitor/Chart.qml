// The big history chart of an Activity detail page: a flowing Spark over
// three hairlines (zero, half, top) with their values in a quiet column on
// the right, and the time span underneath ("2 MIN" ... "NOW").
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

ColumnLayout {
    id: chart

    property var values: []
    property var values2: []
    property real fixedMax: 0
    property real minMax: 1
    property real maxCap: 0
    property int unitBase: 1
    property int capacity: 120
    property var fmt: v => (Number.isInteger(v) ? v : v.toFixed(1)) + "%"

    spacing: 10

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Repeater {
            model: [1, 0.5, 0]
            Item {
                id: grid
                required property real modelData
                x: 0
                y: spark.yAt(modelData)
                width: chart.width
                Rectangle {
                    width: spark.width
                    height: 1
                    color: Theme.trace(Theme.text, grid.modelData === 0 ? 0.12 : 0.06)
                }
                Text {
                    x: spark.width + 14
                    anchors.verticalCenter: parent.top
                    text: chart.fmt(spark.targetMax * grid.modelData)
                    color: Theme.textDim
                    opacity: 0.8
                    font { family: Theme.font; pixelSize: 12; bold: true }
                }
            }
        }

        Spark {
            id: spark
            width: parent.width - 76
            height: parent.height
            values: chart.values
            values2: chart.values2
            fixedMax: chart.fixedMax
            minMax: chart.minMax
            maxCap: chart.maxCap
            unitBase: chart.unitBase
            capacity: chart.capacity
            lineWidth: 3
            open: Theme.milk
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.rightMargin: 76
        Eyebrow { text: Math.round(chart.capacity / 60) + " MIN"; font.pixelSize: 11; font.letterSpacing: 2; opacity: 0.8 }
        Item { Layout.fillWidth: true }
        Eyebrow { text: "NOW"; font.pixelSize: 11; font.letterSpacing: 2; opacity: 0.8 }
    }
}
