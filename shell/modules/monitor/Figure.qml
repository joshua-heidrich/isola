// One figure in the strip at the foot of an Activity detail page: a small
// eyebrow over a bold value. Figures share a row in equal columns.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

ColumnLayout {
    id: fig

    property string label: ""
    property string value: ""

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    spacing: 6

    Eyebrow { text: fig.label; font.pixelSize: 12; font.letterSpacing: 2.5; Layout.fillWidth: true; elide: Text.ElideRight }
    Text {
        Layout.fillWidth: true
        text: fig.value
        color: Theme.text
        elide: Text.ElideRight
        // (three numbers in one: smaller, never cut off)
        fontSizeMode: Theme.milk ? Text.HorizontalFit : Text.FixedSize
        minimumPixelSize: 15
        font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
    }
}
