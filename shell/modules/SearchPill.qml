// =============================================================================
// Search field of the fullscreen modals (shortcuts, activity): a capsule
// with a magnifier that lights up while focused or filtering, the text
// field and a clear chip that fades in with the first character. Key
// events are forwarded through `keyPressed` so the owner keeps its own
// Escape/arrow semantics.
// =============================================================================
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

Plate {
    kind: "sunk"
    id: pill
    glassRole: Plate.Reading

    property string placeholder: "Search…"
    readonly property string text: input.text
    readonly property bool focused: input.activeFocus
    signal keyPressed(var event)

    function clear() { input.text = ""; }
    function setText(t) { input.text = t; }   // debug/scripting via IPC
    function takeFocus() { input.forceActiveFocus(); }

    implicitWidth: 480
    implicitHeight: 56
    radius: Theme.pill
    // Milk: what is written stands on clear glass
    readonly property bool written: Theme.milk && input.text !== ""
    color: written ? Theme.fill : input.activeFocus
        ? Theme.veil(Theme.text, 0.12)
        : Theme.veil(Theme.text, 0.07)
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    HoverGlow { active: !input.activeFocus; reach: 170 }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 18
        spacing: 12

        Text {
            text: "󰍉"
            color: pill.written ? Theme.onDye : input.activeFocus || input.text !== "" ? Theme.accent : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.islandFontSize + 2 }
        }
        TextField {
            id: input
            // (milk: a caret that blinks draws the sheet twice a second)
            Binding { target: input; property: "cursorDelegate"; value: caret; when: Theme.milk }
            Component {
                id: caret
                Rectangle {
                    width: 2
                    color: input.color
                    visible: input.activeFocus && !blink.off
                    Timer { id: blink; property bool off: false; interval: 530; repeat: true; running: Theme.attended; onTriggered: off = !off; onRunningChanged: off = false }
                }
            }
            Layout.fillWidth: true
            background: null
            placeholderText: pill.placeholder
            placeholderTextColor: Theme.textDim
            color: pill.written ? Theme.onDye : Theme.text
            font { family: Theme.font; pixelSize: Theme.fontBody }
            Keys.onPressed: ev => pill.keyPressed(ev)
        }
        // Clear chip
        Text {
            id: clearIcon
            text: "󰅖"
            color: pill.written ? Theme.onDye : Theme.textDim
            opacity: input.text !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontBody }
            Rectangle {
                z: -1
                anchors.centerIn: parent
                width: 36
                height: 36
                radius: Theme.corner(18)
                color: Theme.veil(Theme.textDim, 0.10)
                HoverGlow { watch: clearIcon; margin: 8; reach: 60 }
            }
            MouseArea {
                hoverEnabled: true
                anchors.fill: parent
                anchors.margins: -8
                enabled: input.text !== ""
                onClicked: { pill.clear(); pill.takeFocus(); }
            }
        }
    }
}
