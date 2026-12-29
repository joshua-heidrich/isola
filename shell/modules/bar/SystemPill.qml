// =============================================================================
// System pill, the way into the quick settings: the link (ethernet / wifi /
// offline) opens them on the internet page, Bluetooth (while powered) on its
// page, both green when all is well; the gear opens the main page. The gear is
// a large, muted watermark behind the right end, clipped by the capsule itself
// (GroupPill.backdrop, so it reaches the pill's edge). Under the pointer it
// lights up in the accent and turns a little, and it keeps turning slowly while
// a software update or a security audit runs (SystemState.systemBusy).
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: sys

    signal clicked(string page)       // net | bt | "" for the main page
    easeWidth: false

    // Watermark gear: oversized, mostly outside the capsule, muted
    backdrop: ClippingRectangle {
        anchors.fill: parent
        radius: 999
        color: "transparent"

        Text {
            id: gear
            text: "󰒓"
            color: Theme.accent
            opacity: gearArea.containsMouse ? 0.75 : SystemState.systemBusy ? 0.28 : 0.16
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
                angle: gearArea.containsMouse ? 22 : 0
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

    // Link icon: green online, orange linked without internet, red offline.
    // Bluetooth slides in only while powered: green with a device connected,
    // otherwise in the accent
    component Glyph: Item {
        id: glyph
        property alias text: label.text
        property color tone
        property string page
        implicitWidth: label.implicitWidth + 22
        implicitHeight: label.implicitHeight + 20
        anchors.verticalCenter: parent.verticalCenter
        Text {
            id: label
            anchors.centerIn: parent
            color: glyph.tone
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
        }
        Hotspot { onClicked: sys.clicked(glyph.page) }
    }
    Glyph {
        page: "net"
        text: SystemState.netKind === "ethernet" ? "󰈀"
            : SystemState.netKind === "wifi" ? "󰤨" : "󰤮"
        tone: Theme.level(SystemState.netKind === "none" ? 1 : SystemState.netLimited ? 0.65 : 0)
    }
    Glyph {
        page: "bt"
        text: "󰂯"
        tone: SystemState.btConnected > 0 ? Theme.level(0) : Theme.accent
        // Takes the row's spacing with it, so nothing jumps when it is gone
        property real there: SystemState.btOn ? 1 : 0
        Behavior on there { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        opacity: there
        width: (implicitWidth + 5) * there - 5
        visible: there > 0.001
        enabled: SystemState.btOn
    }
    // Room for the watermark gear at the end
    Item {
        implicitWidth: 40
        implicitHeight: 1
        height: sys.height
        Hotspot {
            id: gearArea
            onClicked: sys.clicked("")
        }
    }
}
