// One page of the quick settings. The main page and the detail pages share
// the island: a detail page comes in from the right while the main page
// steps back to the left, and the island springs to the new height. Scrolls
// when the screen is too small for it.
import QtQuick
import QtQuick.Layouts
import "../../theme"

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
    height: parent.height
    contentWidth: width
    contentHeight: fullHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height + 1

    enabled: current
    visible: opacity > 0
    opacity: current ? 1 : 0
    x: current ? 0 : (root ? -70 : 70) * (Theme.milk ? 0.35 : 1)
    Behavior on opacity { enabled: page.animated; NumberAnimation { duration: page.current ? Theme.animBase : Theme.animFast; easing.type: Easing.OutCubic } }
    Behavior on x { enabled: page.animated; Spring { kind: "smooth" } }
    onCurrentChanged: if (current) contentY = 0

    ColumnLayout {
        id: col
        anchors { top: parent.top; left: parent.left; right: parent.right }
        anchors.margins: page.margin
        spacing: Theme.milk ? 12 : 10
    }
}
