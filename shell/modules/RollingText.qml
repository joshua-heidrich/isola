// =============================================================================
// A short text whose characters roll when they change (clock, numbers): the
// old one lifts away, the new one rises in, all others stand still. The font
// is monospaced, so nothing around it shifts.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"
import "./lock"

Row {
    id: roll

    property string text: ""
    property color color: Theme.text
    property font font
    property bool still: false          // it only steps: nobody is there, or it changes too often

    Repeater {
        model: roll.text.length
        Loader {
            id: cell
            required property int index
            readonly property string letter: roll.text.charAt(index)
            sourceComponent: Theme.liquid ? melting : rolling
            Component { id: rolling; RollingDigit { text: cell.letter; font: roll.font; color: roll.color; still: roll.still } }
            Component { id: melting; Morph { text: cell.letter; font: roll.font; color: roll.color } }
        }
    }
}
