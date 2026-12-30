// One page of the quick settings. The main page and the detail pages share
// the island: a detail page comes in from the right while the main page
// steps back to the left, and the island springs to the new height. Scrolls
// when the screen is too small for it.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../liquid"

Flickable {
    id: page

    property bool current: false
    property bool root: false           // the main page: waits on the left
    property bool animated: true
    readonly property int margin: Theme.milk ? 0 : 18
    default property alias content: col.data
    readonly property alias column: col
    readonly property real fullHeight: col.implicitHeight + 2 * margin

    width: parent.width
    // Milk: below the sheet there is room. (What stands outside of it would be missing while the page fades)
    property real room: 0
    height: Math.max(parent.height, Math.min(fullHeight, parent.height + room))
    contentWidth: width
    contentHeight: fullHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height + 1

    enabled: current
    visible: there > 0
    property real there: current ? 1 : 0
    readonly property bool held: current || there > 0    // what is on it stays until the page has gone
    opacity: Theme.milk ? 1 : there
    layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: liquid/codefade.frag)
    layer.effect: CodeFade { strength: page.there; least: 0.02 }       // (its pictures: Arrival.turn())
    scale: !Theme.milk || current ? 1 : root ? 0.965 : 1.045
    transformOrigin: Item.Left
    Behavior on scale { enabled: Theme.milk && page.animated; Spring { kind: "smooth" } }
    x: current ? 0 : (root ? -70 : 70) * (Theme.milk ? 0.35 : 1)
    // (milk: the one before goes first, its pictures would come back with those of this one)
    Behavior on there {
        id: turn        // (targetValue: `current` may not have reached the durations yet)
        enabled: page.animated
        SequentialAnimation {
            PauseAnimation { duration: Theme.milk && turn.targetValue > 0 && page.there === 0 ? 30 : 0 }
            NumberAnimation { duration: turn.targetValue > 0 ? Theme.animBase : Theme.milk ? 60 : Theme.animFast; easing.type: Easing.OutCubic }
        }
    }
    Behavior on x { enabled: page.animated; Spring { kind: "smooth" } }
    onCurrentChanged: if (current) contentY = 0

    ColumnLayout {
        id: col
        anchors { top: parent.top; left: parent.left; right: parent.right }
        anchors.margins: page.margin
        spacing: Theme.milk ? 12 : 10
    }
}
