// Bottom row of the quick settings: whose session it is (the Google account
// of GNOME Online Accounts, a click manages it) and how to leave it. The
// power icons show their capsule only under the pointer (IconSeg); each one
// confirms in the big overlay.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../theme"
import ".."

RowLayout {
    id: footer

    property string googleAccount: ""
    property bool known: false          // the account service has answered
    signal managed()                    // account settings opened
    signal power(string action)

    function refresh() { acctProc.running = true; }

    Layout.fillWidth: true
    spacing: 12

    Process {
        id: acctProc
        command: [Theme.scripts + "/google-account.sh", "get"]
        stdout: StdioCollector {
            onStreamFinished: { footer.googleAccount = text.trim(); footer.known = true; }
        }
    }

    Plate {
        Layout.fillWidth: true
        implicitHeight: 52
        radius: Theme.pill
        color: Theme.card
        scale: area.pressed ? 0.97 : 1
        Behavior on scale { Spring { kind: "press" } }
        HoverGlow { reach: 130 }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 16
            spacing: 11
            Plate {
                implicitWidth: 38
                implicitHeight: 38
                radius: Theme.pill
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, footer.googleAccount !== "" ? 0.20 : 0.08)
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                Text {
                    anchors.centerIn: parent
                    text: "󰊭"
                    color: footer.googleAccount !== "" ? Theme.accent : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: 19 }
                }
            }
            Text {
                Layout.fillWidth: true
                // The name in front of the @ is enough to know which one
                text: footer.googleAccount !== "" ? footer.googleAccount.split("@")[0]
                    : footer.known ? "Sign in" : "Checking…"
                color: Theme.text
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                Quickshell.execDetached([Theme.scripts + "/google-account.sh", "manage"]);
                footer.managed();
            }
        }
    }
    Row {
        Layout.preferredWidth: 5 * 60
        Layout.preferredHeight: 52
        Repeater {
            model: [["󰌾", "lock"], ["󰗽", "logout"], ["󰤄", "suspend"], ["󰜉", "reboot"], ["󰐥", "poweroff"]]
            IconSeg {
                required property var modelData
                width: 60
                icon: modelData[0]
                onClicked: footer.power(modelData[1])
            }
        }
    }
}
