// =============================================================================
// Power scene: five signs as large as a hand, and under them, larger still, what
// the chosen one does.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel
    property int at: 0

    Keys.onPressed: ev => {
        const n = d.actions.length;
        if (ev.key === Qt.Key_Left || ev.key === Qt.Key_H) at = (at + n - 1) % n;
        else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_L) at = (at + 1) % n;
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) d.run(d.actions[at]);
        else if (ev.key === Qt.Key_Escape) d.close();
        else return;
        ev.accepted = true;
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 470
        Repeater {
            model: s.d.actions
            Rise {
                id: one
                required property var modelData
                required property int index
                readonly property bool here: s.at === index
                width: 0.155 * s.w; height: 420
                depth: here ? 2.4 : 1
                Behavior on depth { Spring { kind: "glide" } }
                Item {
                    id: body
                    anchors.fill: parent
                    Word {
                        anchors.centerIn: parent
                        text: one.modelData.icon
                        size: 300
                        font.letterSpacing: 0
                        dim: !one.here
                        tone: one.here && one.index >= 3 ? Theme.danger : Theme.text
                        scale: one.here ? 1.12 : 0.72
                        Behavior on scale { Spring { kind: "glide" } }
                    }
                }
                Touch { of: body; near: 1; room: 0; onEntered: s.at = one.index; onClicked: s.d.run(one.modelData) }
            }
        }
    }
    Rise {
        id: word
        readonly property real mid: s.w / 2 + (s.at - (s.d.actions.length - 1) / 2) * 0.155 * s.w
        x: mid - width / 2
        Behavior on x { Spring { kind: "glide" } }
        y: 900; width: label.implicitWidth; height: 150
        depth: 1.6
        Morph { id: label; text: s.d.actions[s.at].label; color: s.at >= 3 ? Theme.danger : Theme.text; font { family: Theme.font; pixelSize: 110; weight: Font.ExtraBold; letterSpacing: -5 } }
    }
}
