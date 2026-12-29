// =============================================================================
// What the login screen has on top of the lock screen: the session at the
// bottom left, suspend / restart / power off at the bottom right, the user in
// between (only with more than one), and PAM's words under the password pill.
// It all comes and goes with the pill.
// =============================================================================
import QtQuick
import QtQuick.Effects
import Quickshell
import "../../theme"
import ".."

Item {
    id: ctl

    required property var lockState
    required property var choice
    property string notice: ""
    property real noticeY: 0
    property bool preview: false

    readonly property int edge: 40
    readonly property bool busy: lockState.phase !== "idle"

    // In step with the pill (PasswordPill: 300 ms)
    property real reveal: lockState.revealed && lockState.shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    visible: reveal > 0

    // Each group on a surface of its own, like the bar's pills
    component Base: Rectangle {
        height: 52
        radius: 999
        color: Theme.paneBg
        opacity: ctl.reveal
        enabled: !ctl.busy
        y: ctl.height - ctl.edge - height + 12 * (1 - ctl.reveal)
    }

    Base {
        visible: ctl.choice.sessions.length > 1
        x: ctl.edge
        width: ctl.choice.sessions.length * 140
        SegmentedPill {
            anchors.fill: parent
            quiet: true
            options: ctl.choice.sessions
            current: ctl.choice.session
            onPicked: key => ctl.choice.session = key
        }
    }

    Base {
        visible: ctl.choice.users.length > 1
        x: (ctl.width - width) / 2
        width: ctl.choice.users.length * 150
        SegmentedPill {
            anchors.fill: parent
            quiet: true
            options: ctl.choice.users
            current: ctl.choice.user
            onPicked: key => {
                ctl.choice.user = key;
                ctl.lockState.clear();
            }
        }
    }

    Row {
        x: ctl.width - ctl.edge - width
        y: ctl.height - ctl.edge - height + 12 * (1 - ctl.reveal)
        spacing: 12
        opacity: ctl.reveal
        enabled: !ctl.busy
        Repeater {
            model: [
                { icon: "󰤄", verb: "suspend" },
                { icon: "󰜉", verb: "reboot" },
                { icon: "󰐥", verb: "poweroff" }
            ]
            Rectangle {
                id: disc
                required property var modelData
                width: 52
                height: 52
                radius: 999
                color: Theme.paneBg
                scale: area.pressed ? 0.9 : 1
                Behavior on scale { Spring { kind: "press" } }
                Rectangle {
                    anchors.fill: parent
                    radius: 999
                    color: Qt.rgba(Theme.textDim.r, Theme.textDim.g, Theme.textDim.b, 0.10)
                    HoverGlow { watch: disc; reach: 60 }
                }
                Text {
                    anchors.centerIn: parent
                    text: disc.modelData.icon
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 22 }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (!ctl.preview) Quickshell.execDetached(["systemctl", disc.modelData.verb])
                }
            }
        }
    }

    // Keeps the words while they fade out
    Text {
        property string kept: ""
        readonly property string now: ctl.notice
        onNowChanged: if (now !== "") kept = now
        anchors.horizontalCenter: parent.horizontalCenter
        y: ctl.noticeY
        text: kept
        color: Theme.text
        opacity: now !== "" ? ctl.reveal : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.base
            shadowBlur: 0.8
            shadowOpacity: 0.85
            blurMax: 24
        }
    }
}
