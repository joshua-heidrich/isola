// =============================================================================
// System pill: CPU + RAM + GPU load, each colored by how busy it is (green
// to red, Theme.level), then link state (ethernet / wifi / offline) and
// bluetooth (while powered), green when all is well - ONE field. The gear is not a value but the meaning of the whole pill, so it sits as a
// large, muted watermark behind the right end, clipped by the capsule
// itself (GroupPill.backdrop, so it reaches the pill's edge); it
// brightens and turns a little on hover, and keeps turning slowly while a
// software update or a security audit runs (SystemState.systemBusy). A
// click opens quick settings.
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: sys

    signal clicked()

    // Watermark gear: oversized, mostly outside the capsule, muted
    backdrop: ClippingRectangle {
        anchors.fill: parent
        radius: 999
        color: "transparent"

        Text {
            id: gear
            text: "󰒓"
            color: Theme.accent
            opacity: sysArea.containsMouse ? 0.34 : SystemState.systemBusy ? 0.28 : 0.16
            font { family: Theme.font; pixelSize: Math.round(sys.height * 1.9) }
            anchors.right: parent.right
            anchors.rightMargin: -Math.round(sys.height * 0.55)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(sys.height * 0.18)
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            // Hover tilt on a transform of its own, so it composes with the spin
            transform: Rotation {
                origin.x: gear.width / 2
                origin.y: gear.height / 2
                angle: sysArea.containsMouse ? 22 : 0
                Behavior on angle { Spring { kind: "pop" } }
            }
            // Work spin (update / audit): one turn per 8 s; on stop it glides on to the
            // next tooth (the cog has 8, so every 45 degrees looks the same)
            RotationAnimation on rotation {
                id: spin
                running: SystemState.systemBusy
                from: 0; to: 360
                duration: 8000
                loops: Animation.Infinite
                onStopped: {
                    settle.from = gear.rotation;
                    settle.to = Math.ceil(gear.rotation / 45) * 45;
                    settle.start();
                }
            }
            NumberAnimation {
                id: settle
                target: gear
                property: "rotation"
                duration: 600
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        radius: 999
        color: "transparent"
        implicitHeight: sysRow.implicitHeight + 20
        // Extra room on the right where the watermark gear peeks in
        implicitWidth: sysRow.implicitWidth + 32 + 30
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: sysRow
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16

            TextMetrics { id: twoDigits; font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true } text: "00%" }

            Repeater {
                model: [["󰻠", "cpu"], ["󰍛", "mem"], ["󰢮", "gpu"]]
                delegate: Row {
                    id: stat
                    required property var modelData
                    readonly property int load: SystemState[modelData[1]]
                    // Green up to 40 %, yellow around 60, orange 75, red from 95
                    property color tone: Theme.level((load - 40) / 55)
                    Behavior on tone { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    Text {
                        id: statIcon
                        text: stat.modelData[0]
                        color: stat.tone
                        font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                    }
                    // Always room for two digits: the pill (and everything
                    // left of it) stands still while the numbers change
                    Text {
                        width: Math.max(implicitWidth, twoDigits.advanceWidth)
                        text: stat.load + "%"
                        color: stat.tone
                        font: statIcon.font
                    }
                }
            }
            // Link icon: green online, orange linked without internet, red
            // offline. Bluetooth slides in only while powered: green with a
            // device connected, otherwise in the accent
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: SystemState.netKind === "ethernet" ? "󰈀"
                        : SystemState.netKind === "wifi" ? "󰤨" : "󰤮"
                    color: Theme.level(SystemState.netKind === "none" ? 1 : SystemState.netLimited ? 0.65 : 0)
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰂯"
                    leftPadding: 10
                    color: SystemState.btConnected > 0 ? Theme.level(0) : Theme.accent
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    opacity: SystemState.btOn ? 1 : 0
                    width: SystemState.btOn ? implicitWidth : 0
                    clip: true
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                }
            }
        }


        MouseArea {
            id: sysArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: sys.clicked()
        }
    }
}
