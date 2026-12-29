// =============================================================================
// Glass look: a list without rows or a marked line. The chosen one is large and
// near, the others step back the further they are from it, and melt at both
// ends. The keys or the pointer turn it.
//   Wheel { model: ...; title: m => m.name; sub: m => m.comment; icon: m => url }
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../theme"

ListView {
    id: wheel

    property var title: m => ""
    property var sub: m => ""
    property var icon: null
    property bool round: false          // covers: discs instead of icons
    property var tone: m => Theme.text
    property real size: 76
    property real pitch: 1.55 * size
    signal picked(var entry, int button)

    currentIndex: 0
    boundsBehavior: Flickable.DragOverBounds
    preferredHighlightBegin: 0.30 * height
    preferredHighlightEnd: 0.62 * height
    highlightRangeMode: ListView.ApplyRange
    highlightMoveDuration: 380
    topMargin: 0.06 * height
    bottomMargin: 0.3 * height
    delegate: Item {
        id: row
        required property var modelData
        required property int index
        readonly property int away: Math.abs(index - wheel.currentIndex)
        readonly property bool current: away === 0
        property real near: current ? 1 : away === 1 ? 0.74 : away === 2 ? 0.62 : 0.56
        Behavior on near { Spring { kind: "touch" } }
        readonly property real place: y - wheel.contentY + height / 2
        width: wheel.width
        height: wheel.pitch
        opacity: Math.max(0, Math.min(1, place / 150, (wheel.height - place) / 260))
        visible: opacity > 0.01
        Item {
            id: body
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: parent.height
            scale: row.near
            transformOrigin: Item.Left
            ClippingRectangle {
                id: pic
                visible: wheel.icon !== null
                x: (1.25 * wheel.size / row.near - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 1.25 * wheel.size : 0; height: width
                radius: wheel.round ? width / 2 : 0
                color: "transparent"
                opacity: Theme.objectA
                Image {
                    anchors.fill: parent
                    sourceSize: Qt.size(192, 192)
                    fillMode: wheel.round ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                    asynchronous: true; mipmap: true
                    source: wheel.icon ? wheel.icon(row.modelData) : ""
                }
            }
            Word {
                id: name
                x: pic.visible ? (pic.width + 44) / row.near : 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, (parent.width - x) / row.near - (more.visible ? 200 : 0))
                text: wheel.title(row.modelData)
                size: wheel.size
                dim: !row.current
                tone: wheel.tone(row.modelData)
                maximumLineCount: 1
            }
            Word {
                id: more
                visible: text !== "" && opacity > 0.01
                opacity: row.current ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                anchors { left: name.right; leftMargin: 40; baseline: name.baseline }
                width: Math.min(implicitWidth, wheel.width - x)
                text: wheel.sub(row.modelData)
                size: 0.46 * wheel.size
                dim: true
                maximumLineCount: 1
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: if (!wheel.moving) wheel.currentIndex = row.index
            onClicked: ev => { wheel.currentIndex = row.index; wheel.picked(row.modelData, ev.button); }
        }
    }
}
