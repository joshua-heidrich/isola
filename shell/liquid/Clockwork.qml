// =============================================================================
// Glass look: the time. The same piece in the bar and as large as the desk, so
// the one can grow into the other. Digits stand close, the colon between them
// takes only the room it needs; a digit that changes gives way on its own.
// =============================================================================
import QtQuick
import "../theme"

Row {
    id: clock

    property string text: "00:00"
    property real size: 40
    property color tone: Theme.text
    readonly property real step: 0.545 * size

    height: 0.76 * size                 // that of the digits, nothing above and below
    Repeater {
        model: clock.text.length
        Item {
            id: cell
            required property int index
            readonly property string letter: clock.text.charAt(index)
            readonly property bool colon: letter === ":"
            width: colon ? 0.34 * clock.size : clock.step
            height: clock.height
            Morph {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (cell.colon ? -0.335 : -0.275) * clock.size
                text: cell.letter
                color: clock.tone
                ms: 700
                font { family: Theme.font; pixelSize: clock.size; weight: Font.ExtraBold }
            }
        }
    }
}
