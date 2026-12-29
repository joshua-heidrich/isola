// =============================================================================
// Glass look: a password. Every letter is a bead of glass that drops in and rolls
// up to the others; a wave of light runs through them while they are checked, and
// they are shaken off when it was wrong. Under them, one line of what is going on.
// `prompt` is the AuthPrompt scope.
// =============================================================================
import QtQuick
import "../theme"

FocusScope {
    id: beads

    required property var prompt
    property real size: 46
    property bool centered: true
    readonly property int count: Math.min(prompt.password.length, 22)
    readonly property bool wrong: prompt.wrong > 0 && prompt.password === "" && prompt.phase === "idle"
    function takeFocus() { input.forceActiveFocus(); }

    height: 4.2 * size
    focus: true
    MouseArea { anchors.fill: parent; onClicked: beads.takeFocus() }

    property real shift: 0
    property real red: 0
    Connections {
        target: beads.prompt
        function onFailuresChanged() { shake.restart(); }
        function onPasswordChanged() { if (input.text !== beads.prompt.password) input.text = beads.prompt.password; }
    }
    ParallelAnimation {
        id: shake
        SequentialAnimation {
            NumberAnimation { target: beads; property: "shift"; to: -30; duration: 70; easing.type: Easing.OutSine }
            NumberAnimation { target: beads; property: "shift"; to: 24; duration: 110; easing.type: Easing.InOutSine }
            NumberAnimation { target: beads; property: "shift"; to: -15; duration: 105; easing.type: Easing.InOutSine }
            NumberAnimation { target: beads; property: "shift"; to: 8; duration: 100; easing.type: Easing.InOutSine }
            NumberAnimation { target: beads; property: "shift"; to: 0; duration: 95; easing.type: Easing.OutSine }
        }
        SequentialAnimation {
            NumberAnimation { target: beads; property: "red"; to: 1; duration: 120 }
            NumberAnimation { target: beads; property: "red"; to: 0; duration: 1100; easing.type: Easing.InOutQuad }
        }
    }
    property real wave: 0
    NumberAnimation on wave { running: beads.prompt.phase === "checking"; from: 0; to: 1; duration: 1100; loops: Animation.Infinite }

    TextInput {
        id: input
        width: 0; height: 0; opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: beads.prompt.phase !== "idle"
        onTextChanged: if (text !== beads.prompt.password) beads.prompt.password = text
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) beads.prompt.submit();
            else if (ev.key === Qt.Key_Escape) beads.prompt.cancel();
            else return;
            ev.accepted = true;
        }
    }

    Item {
        id: string
        x: beads.shift + (beads.centered ? (beads.width - width) / 2 : 0)
        width: beads.count > 0 ? beads.count * 1.5 * beads.size - 0.5 * beads.size : 0
        Behavior on width { Spring { kind: "touch" } }
        height: 1.4 * beads.size
        Repeater {
            model: 22
            Rectangle {
                id: bead
                required property int index
                readonly property bool here: index < beads.count
                property real t: here ? 1 : 0
                Behavior on t { Spring { kind: "touch" } }
                width: beads.size; height: width; radius: width / 2
                x: index * 1.5 * beads.size
                y: 0.2 * beads.size - 1.6 * beads.size * (1 - t) - (beads.prompt.phase === "checking" ? 0.32 * beads.size * Math.max(0, Math.sin(2 * Math.PI * (beads.wave - index / 14))) : 0)
                scale: Math.max(0, 0.3 + 0.7 * t)
                visible: t > 0.02
                opacity: Math.min(1, t)
                color: beads.prompt.phase === "unlocking" ? Theme.accent : Theme.text
                Behavior on color { ColorAnimation { duration: 240 } }
            }
        }
    }
    // Nothing typed yet: the place where it goes
    Rectangle {
        x: beads.shift + (beads.centered ? (beads.width - width) / 2 : 0)
        y: 0.2 * beads.size
        width: 0.16 * beads.size; height: beads.size; radius: width / 2
        color: Theme.blend(Theme.accent, Theme.danger, beads.red)
        opacity: beads.count === 0 && beads.prompt.phase === "idle" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
    Word {
        x: beads.centered ? (beads.width - width) / 2 : 0
        y: 2.6 * beads.size
        size: 36
        dim: !beads.wrong
        tone: beads.wrong ? Theme.danger : Theme.text
        text: beads.prompt.phase === "checking" ? "One moment" : beads.prompt.phase === "unlocking" ? "Thank you" : beads.wrong ? "That was not it" : beads.prompt.capsLock ? "Caps Lock is on" : "Password"
    }
}
