// =============================================================================
// Glass look: a picture is no glass, it lies in a setting of glass. A ring that
// bends light, around the picture with a little air between the two.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    property real rim: 8

    visible: Theme.liquid
    anchors.fill: parent
    color: "transparent"
    border.width: rim
    border.color: Theme.text
}
