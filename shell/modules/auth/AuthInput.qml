// =============================================================================
// Password field of the polkit prompts: the lock screen's pill (dots, wave
// while checking, shake and red flush on a wrong password) with a line below
// it that names the keys or the mistake.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../lock"
import "../monitor"

ColumnLayout {
    id: field

    required property var prompt       // AuthPrompt scope

    spacing: 14
    function takeFocus() { input.forceActiveFocus(); }

    PasswordPill {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 360
        Layout.preferredHeight: 60
        lockState: field.prompt
        base: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)

        Text {
            anchors.centerIn: parent
            text: "Password"
            color: Theme.textDim
            opacity: field.prompt.password === "" && field.prompt.phase === "idle" ? 0.8 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontBody }
        }
        MouseArea { anchors.fill: parent; onClicked: field.takeFocus() }

        // Takes the keys (layout, compose and paste included); the pill
        // draws the dots
        TextInput {
            id: input
            width: 0
            height: 0
            opacity: 0
            echoMode: TextInput.Password
            readOnly: field.prompt.phase !== "idle"
            onTextChanged: if (text !== field.prompt.password) field.prompt.password = text
            Keys.onPressed: ev => {
                if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) field.prompt.submit();
                else if (ev.key === Qt.Key_Escape) field.prompt.cancel();
                else return;
                ev.accepted = true;
            }
            Connections {
                target: field.prompt
                function onPasswordChanged() { if (input.text !== field.prompt.password) input.text = field.prompt.password; }
            }
        }
    }
    DimText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        readonly property bool wrong: field.prompt.wrong > 0 && field.prompt.password === "" && field.prompt.phase === "idle"
        text: field.prompt.phase === "checking" ? "Checking…"
            : field.prompt.phase === "unlocking" ? "Thank you"
            : wrong ? "Wrong password, try again"
            : field.prompt.capsLock ? "Caps Lock is on" : "Enter to confirm  ·  Esc to cancel"
        color: wrong ? Theme.danger : Theme.textDim
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        font.pixelSize: Theme.fontCaption - 2
    }
}
