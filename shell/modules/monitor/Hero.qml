// The opening of every Activity detail page: eyebrow, a big live number
// and a dim summary line, with a legend beside it when the chart shows
// two series - then the large history chart, which takes all the height
// the page's specifics leave over.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

ColumnLayout {
    id: hero

    property string eyebrow: ""
    property string value: ""
    property string summary: ""
    property real alarm: 0              // how bad it is, as in Theme.level()
    property var legend: []             // [first series, second series] labels
    property var values: []
    property var values2: []
    property real fixedMax: 0
    property real minMax: 1
    property real maxCap: 0
    property int unitBase: 1
    property int capacity: 120
    property var fmt: v => (Number.isInteger(v) ? v : v.toFixed(1)) + "%"

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 0

    Eyebrow { text: hero.eyebrow; accent: true; Layout.fillWidth: true; elide: Text.ElideRight }
    RollingText {
        Layout.topMargin: 6
        visible: Theme.milk
        text: visible ? hero.value : ""
        still: !Theme.glide
        color: Theme.reading(hero.alarm, Theme.text, font.pixelSize)
        font { family: Theme.headFont; pixelSize: 80; weight: Font.ExtraBold }
    }
    BigText {
        Layout.fillWidth: true
        Layout.topMargin: 6
        visible: !Theme.milk
        text: hero.value
        font.pixelSize: 64
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 36
    }
    // The legend stands beside the summary, not the number: that one grows
    RowLayout {
        Layout.fillWidth: true
        Layout.rightMargin: hero.legend.length > 0 ? 76 : 0
        spacing: 24
        DimText { text: hero.summary; Layout.fillWidth: true }
        // Legend for two-series charts: the second line is the dimmer one
        Row {
            spacing: 22
            visible: hero.legend.length > 0
            Repeater {
                model: hero.legend
                Row {
                    required property int index
                    required property string modelData
                    spacing: 8
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10; height: 10; radius: 5
                        color: Theme.milk && index > 0 ? Theme.text : Theme.accent
                        opacity: index === 0 || Theme.milk ? 1 : 0.45
                    }
                    DimText { text: modelData }
                }
            }
        }
    }

    Chart {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 160
        Layout.topMargin: 30
        values: hero.values
        values2: hero.values2
        fixedMax: hero.fixedMax
        minMax: hero.minMax
        maxCap: hero.maxCap
        unitBase: hero.unitBase
        capacity: hero.capacity
        fmt: hero.fmt
    }
}
