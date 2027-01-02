// =============================================================================
// Previous, play and next as the end of a pill: three fields as tall as the
// pill and one accent field that glides to the one under the pointer: straight where the pill goes on, on the last one the pill's
// own cap.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

Item {
    id: ctl

    property bool playing: false
    property real field: 57
    readonly property bool over: at >= 0
    signal previous()
    signal toggled()
    signal next()

    property int at: -1             // the field under the pointer
    property bool pressed: false
    implicitWidth: 3 * field

    Rectangle {
        id: capsule
        readonly property int glassRole: Plate.Control
        // Stays where it was while it fades, and appears in place
        property int last: 0
        x: last * ctl.field
        width: ctl.field
        height: parent.height
        topRightRadius: Math.max(0, height / 2 - Math.max(0, ctl.width - x - width))
        bottomRightRadius: topRightRadius
        color: Theme.fill
        EdgeSpill { side: -1 }
        EdgeSpill { side: 1; room: ctl.width - capsule.x - capsule.width - capsule.height / 2 }
        opacity: ctl.over ? 1 : 0
        visible: opacity > 0
        Behavior on x { enabled: capsule.opacity > 0.3; Spring { kind: "snappy" } }
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    onAtChanged: if (at >= 0) capsule.last = at

    Repeater {
        model: [["󰒮"], ["󰐊", "󰏤"], ["󰒭"]]      // two icons crossfade
        Item {
            id: key
            required property int index
            required property var modelData
            x: index * ctl.field
            width: ctl.field
            height: ctl.height
            scale: ctl.pressed && ctl.at === index ? 0.84 : 1
            Behavior on scale { Spring { kind: "press" } }
            Repeater {
                model: key.modelData
                Text {
                    required property int index
                    required property string modelData
                    anchors.centerIn: parent
                    text: modelData
                    color: ctl.at === key.index ? Theme.accentFg : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    opacity: key.modelData.length === 1 || (index === 1) === ctl.playing ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.fontSize + (key.index === 1 ? 6 : 3) }
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function field(x) { return Math.max(0, Math.min(2, Math.floor(x / ctl.field))); }
        onPositionChanged: ev => { if (!pressed) ctl.at = field(ev.x); }
        onEntered: ctl.at = field(mouseX)
        onExited: ctl.at = -1
        onPressedChanged: ctl.pressed = pressed
        onClicked: ev => {
            const f = field(ev.x);
            if (f === 0) ctl.previous(); else if (f === 1) ctl.toggled(); else ctl.next();
        }
    }
}
