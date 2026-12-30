// =============================================================================
// Bell segment of the center pill: the notification center's trigger,
// between the weather and the media segment. A bare bell (outline) while the history
// is empty; with notifications the count slides in next to it. Anything that
// arrived since the center was last open lights the bell in the accent,
// and each new notification makes it swing once, like a struck bell.
// Do not disturb shows the struck-through bell and keeps it quiet: no
// glow, no swing. A click opens the notification center.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

Rectangle {
    id: bell

    property var store: null
    signal clicked()

    readonly property int count: store?.count ?? 0
    readonly property bool dnd: store?.dnd ?? false
    readonly property bool fresh: (store?.unseen ?? 0) > 0 && !dnd
    // The last count, kept while the number fades out at zero
    property int shownCount: 0
    onCountChanged: if (count > 0) shownCount = count

    // ---- The swing: a struck bell, swinging out and settling ----
    property real swing: 0
    SequentialAnimation {
        id: ring
        NumberAnimation { target: bell; property: "swing"; to: 18; duration: 70; easing.type: Easing.OutSine }
        NumberAnimation { target: bell; property: "swing"; to: -14; duration: 120; easing.type: Easing.InOutSine }
        NumberAnimation { target: bell; property: "swing"; to: 9; duration: 110; easing.type: Easing.InOutSine }
        NumberAnimation { target: bell; property: "swing"; to: -5; duration: 100; easing.type: Easing.InOutSine }
        NumberAnimation { target: bell; property: "swing"; to: 0; duration: 90; easing.type: Easing.OutSine }
    }
    Connections {
        target: bell.store
        ignoreUnknownSignals: true
        function onArrived() { if (!bell.dnd) ring.restart(); }
    }

    // Same geometry as a Seg
    radius: 999
    color: "transparent"
    implicitHeight: glyph.implicitHeight + 20
    implicitWidth: row.width + 32
    anchors.verticalCenter: parent.verticalCenter

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0

        Text {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            text: bell.dnd ? "󰂛" : bell.count > 0 ? "󰂚" : "󰂜"
            color: bell.fresh ? Theme.accent : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
            // Hangs from its top: the swing pivots where a bell hangs
            transform: Rotation {
                origin.x: glyph.width / 2
                origin.y: 2
                angle: bell.swing
            }
        }
        // The count slides in next to the bell and out again
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !Theme.milk
            text: bell.shownCount
            leftPadding: 8
            color: bell.fresh ? Theme.accent : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
            width: bell.count > 0 ? implicitWidth : 0
            opacity: bell.count > 0 ? 1 : 0
            clip: true
            Behavior on width { Spring { kind: "snappy" } }
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }
        // Milk: one more, and the digit rolls on
        Item {
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.milk
            width: bell.count > 0 ? number.width + 8 : 0
            height: number.height
            opacity: bell.count > 0 ? 1 : 0
            clip: true
            Behavior on width { Spring { kind: "snappy" } }
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            RollingText {
                id: number
                x: 8
                text: bell.shownCount
                color: bell.fresh ? Theme.accent : Theme.textDim
                font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
            }
        }
    }


    Hotspot {
        onClicked: bell.clicked()
    }
}
