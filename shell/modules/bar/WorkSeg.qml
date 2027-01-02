// =============================================================================
// Content of the health pill: a state icon with an optional number, and a
// second icon with a value behind it. No words - the icons and their colors
// carry the state. While `busy` the activity slides in before them, with an
// icon and a word for what is going on; the state stays readable next to it.
// The progress itself fills the whole pill behind (ProgressFill.qml). With
// `waiting` (password dialog) the activity's icon pulses. The first state icon
// is a button (PillAction.qml): one action, the one for what is under way. A
// click beside it opens something.
// =============================================================================
import QtQuick
import "../../theme"

Rectangle {
    id: seg

    property string icon: ""
    property string label: ""
    // What is going on right now, only shown while busy
    property string activityIcon: ""
    property string activity: ""
    property string count: ""         // "2/5" behind it
    // Position in the whole process, as dots: there from the first step to
    // the last, also while it rests (paused, waiting for a restart)
    property int steps: 0
    property int step: 0
    property color stepColor: Theme.accent
    // A second value behind the label, in its own color
    property string tailIcon: ""
    property string tail: ""
    property color tailFg: Theme.text
    property color fg: Theme.text
    property bool busy: false
    property bool building: false
    property bool waiting: false
    property bool filled: false       // the progress lies behind it, or still fades there
    // What the first icon turns into under the pointer; "" = not clickable now
    property string actionIcon: ""
    property real edge: 8     // room between this and the pill's outline (GroupPill)
    signal clicked()          // on the text
    signal acted()
    signal tailClicked()

    radius: 999
    color: "transparent"
    anchors.verticalCenter: parent.verticalCenter
    implicitHeight: row.implicitHeight + 20
    implicitWidth: row.implicitWidth + 32
    Behavior on implicitWidth { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

    // Beside the button, which has an area of its own on top: what is going on
    // before it, the second value behind it. Without an action the state
    // itself belongs to the first of the two
    readonly property bool acting: actionIcon !== ""
    readonly property real border: row.x + divider.x + divider.width / 2
    Hotspot {
        id: main
        anchors { fill: undefined; top: parent.top; bottom: parent.bottom }
        x: -seg.edge
        width: Math.max(0, seg.edge + (seg.acting ? row.x + button.x - button.leftPad
            : seg.tail !== "" ? seg.border : seg.width + seg.edge))
        visible: width > 8
        onClicked: seg.clicked()
    }
    Hotspot {
        id: second
        anchors { fill: undefined; top: parent.top; bottom: parent.bottom }
        x: seg.border
        width: seg.width + seg.edge - x
        visible: seg.tail !== ""
        onClicked: seg.tailClicked()
    }
    readonly property bool hovered: main.containsMouse || second.containsMouse || button.over

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 11

        Item {
            id: act
            // Keeps the last words while it slides out
            property string icon: ""
            property string text: ""
            property string count: ""
            function take() { if (seg.busy) { icon = seg.activityIcon; text = seg.activity; count = seg.count; } }
            Connections {
                target: seg
                function onBusyChanged() { act.take(); }
                function onActivityChanged() { act.take(); }
                function onCountChanged() { act.take(); }
                function onActivityIconChanged() { act.take(); }
            }
            Component.onCompleted: take()

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: seg.busy ? actRow.implicitWidth : 0
            implicitHeight: actRow.implicitHeight
            width: implicitWidth
            clip: width < actRow.implicitWidth - 0.5
            opacity: seg.busy ? 1 : 0
            visible: width > 0.5
            Behavior on implicitWidth { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

            Row {
                id: actRow
                spacing: 10
                Text {
                    id: actGlyph
                    anchors.verticalCenter: parent.verticalCenter
                    text: act.icon
                    color: Theme.accent
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1 }
                    // Swing about the grip. Only the live build glyph moves,
                    // never a pending fix or the adjacent package name.
                    transform: Rotation {
                        id: hammer
                        origin.x: actGlyph.width * 0.45
                        origin.y: actGlyph.height * 0.78
                        SequentialAnimation on angle {
                            running: seg.building && seg.busy && !seg.waiting && actGlyph.visible && Theme.glide
                            loops: Animation.Infinite
                            onStopped: hammer.angle = 0
                            NumberAnimation { to: 24; duration: 310; easing.type: Easing.InOutSine }
                            NumberAnimation { to: -32; duration: 140; easing.type: Easing.InQuad }
                            NumberAnimation { to: -12; duration: 110; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 180; easing.type: Easing.InOutSine }
                            PauseAnimation { duration: 410 }
                        }
                    }
                    SequentialAnimation on opacity {
                        running: seg.waiting
                        loops: Animation.Infinite
                        onStopped: actGlyph.opacity = 1
                        NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: act.text
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    text: act.count
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontSize; bold: true }
                }
            }
        }
        Item {
            id: dots
            property int n: 0                // stays while it slides out
            readonly property int want: seg.steps
            onWantChanged: if (want > 0) n = want
            Component.onCompleted: n = want
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: seg.steps > 0 ? dotRow.implicitWidth + 17 : 0     // clear of the field around the button
            implicitHeight: 6
            width: implicitWidth
            clip: true
            opacity: seg.steps > 0 ? 1 : 0
            visible: width > 0.5
            Behavior on implicitWidth { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
            Row {
                id: dotRow
                spacing: 5
                Repeater {
                    model: dots.n
                    Rectangle {
                        required property int index
                        width: index === seg.step ? 16 : 6
                        height: 6
                        radius: 3
                        color: index === seg.step ? seg.stepColor : index < seg.step ? Theme.accent
                            : Theme.trace(Theme.text, 0.28)
                        Behavior on width { Spring { kind: "snappy" } }
                        Behavior on color { ColorAnimation { duration: Theme.animSheet } }
                    }
                }
            }
        }
        PillAction {
            id: button
            icon: seg.icon
            label: seg.label
            actionIcon: seg.actionIcon
            fg: seg.fg
            hinted: seg.hovered
            filled: seg.filled
            pillHeight: seg.height
            // First in the pill: up to the pill's own edge
            first: !act.visible && !dots.visible
            leftPad: first ? row.x + seg.edge : 16
            rightPad: row.spacing + divider.width / 2
            onClicked: seg.acted()
        }
        // The process and what it is about on one side, the second value on
        // the other
        Item {
            id: divider
            anchors.verticalCenter: parent.verticalCenter
            visible: seg.tail !== ""
            width: 11                        // room on both sides, as if between two segments
            height: 18
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 1
                height: parent.height
                // (where the light ends is a line of its own)
                opacity: button.hot || second.containsMouse || main.containsMouse && !seg.acting ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                color: seg.filled ? Theme.trace(Theme.text, 0.28) : Theme.veil(Theme.text, 0.25)
            }
        }
        Text {
            id: tailGlyph
            visible: seg.tail !== ""
            text: seg.tailIcon
            color: seg.tailFg
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
        }
        Text {
            text: seg.tail
            visible: text !== ""
            color: seg.tailFg
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
        }
    }
}
