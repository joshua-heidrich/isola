// =============================================================================
// Before the machine goes off: one sign as large as the desk is high. A click on
// it or Enter does it, anything else does not.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property var act: d.shownAction

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) d.confirm();
        else if (ev.key === Qt.Key_Escape) d.cancel();
        ev.accepted = true;
    }
    Flight {
        x: (s.w - width) / 2; y: 300
        width: sign.implicitWidth; height: sign.implicitHeight
        depth: 2.6
        Item {
            id: body
            anchors.fill: parent
            Word { id: sign; text: s.act.icon; size: 640; font.letterSpacing: 0; tone: s.act.danger ? Theme.danger : Theme.text }
        }
        Touch { of: body; near: 1.05; onClicked: s.d.confirm() }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1170; width: what.implicitWidth; height: 170
        depth: 1.6
        Word { id: what; text: ({ lock: "Lock", logout: "Log out", suspend: "Sleep", reboot: "Restart", poweroff: "Power off" })[s.d.shown] ?? ""; size: 150; tone: s.act.danger ? Theme.danger : Theme.text }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1384; width: note.implicitWidth; height: 50
        depth: 0.7
        Word { id: note; size: 38; dim: true; text: s.d.shown === "reboot" && s.d.restartNote !== "" ? s.d.restartNote.replace(/\s*·\s*/g, ", ") : "Enter does it, Escape does not" }
    }
}
