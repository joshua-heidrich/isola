// =============================================================================
// System pill: the speaker opens the sound island. The link (ethernet / wifi /
// offline) opens quick settings on the internet page, Bluetooth (while powered) on its
// page, both green when all is well; the gear opens the main page. The gear is
// a large, muted watermark behind the right end, clipped by the capsule itself
// (GroupPill.backdrop, so it reaches the pill's edge). Under the pointer its
// outline lights up in the accent and it turns a little, and it keeps turning slowly while
// a software update or a security audit runs (SystemState.systemBusy).
// =============================================================================
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: sys

    signal clicked(string page)       // net | bt | "" for the main page
    signal soundRequested()
    required property var devices
    easeWidth: false

    // Watermark gear: oversized, mostly outside the capsule, muted
    // (milk: a sign like the two beside it, below)
    backdrop: ClippingRectangle {
        visible: !Theme.milk
        anchors.fill: parent
        radius: 999
        color: "transparent"

        // The cog of the icon font as a shape, so its outline can light up
        Shape {
            id: gear
            property real line: gearArea.pressed ? 3.2 : 2
            property real lit: gearArea.containsMouse ? 1 : 0
            property real body: SystemState.systemBusy ? 0.28 : 0.16
            Behavior on lit { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            Behavior on body { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            Behavior on line { Spring { kind: "press" } }
            // The hub is the origin of the path
            x: Math.round(parent.width - sys.height * 0.245)
            y: Math.round(sys.height * 0.68)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                scale: Qt.size(sys.height * 0.0019, sys.height * 0.0019)
                fillColor: Theme.veil(Theme.accent, gear.body)
                strokeColor: Theme.veil(Theme.accent, gear.lit)
                strokeWidth: gear.line
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: "M0 146Q-61 146 -104 104Q-146 61 -146 0Q-146 -61 -104 -104Q-61 -146 0 -146Q61 -146 104 -104Q1"
                    + "46 -61 146 0Q146 61 104 104Q61 146 0 146ZM311 41Q313 18 312 0Q312 -18 311 -41L398 -109Q404 -"
                    + "115 405 -122Q406 -129 402 -137L318 -281Q316 -287 308 -290Q301 -293 293 -289L189 -248Q154 -27"
                    + "5 119 -289L104 -398Q104 -406 98 -411Q92 -416 84 -416L-84 -416Q-92 -416 -98 -411Q-104 -406 -1"
                    + "04 -398L-119 -289Q-154 -275 -189 -248L-293 -289Q-301 -293 -308 -290Q-316 -287 -318 -281L-402"
                    + " -137Q-406 -129 -405 -122Q-404 -115 -398 -109L-311 -41Q-313 -18 -312 0Q-312 18 -311 41L-398 "
                    + "109Q-404 115 -405 122Q-406 129 -402 137L-318 281Q-316 287 -308 290Q-301 293 -293 289L-189 24"
                    + "8Q-154 275 -119 289L-104 398Q-104 406 -98 411Q-92 416 -84 416L84 416Q92 416 98 411Q104 406 1"
                    + "04 398L119 289Q156 273 189 248L293 289Q301 293 308 290Q316 287 318 281L402 137Q406 129 405 1"
                    + "22Q404 115 398 109Z" }
            }
            // Hover tilt on a transform of its own, so it composes with the spin
            transform: Rotation {
                angle: gearArea.containsMouse ? 22 : 0
                Behavior on angle { Spring { kind: "pop" } }
            }
            transformOrigin: Item.TopLeft
            // Work spin (update / audit): one turn per 8 s; on stop it glides on to the
            // next tooth (the cog has 8, so every 45 degrees looks the same)
            RotationAnimation on rotation {
                id: spin
                running: SystemState.systemBusy && !Theme.milk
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
        property alias turn: label.rotation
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
    // Keep the speaker in one place when a Bluetooth device connects.
    Item {
        id: speaker
        readonly property var audio: sys.devices?.sink?.audio ?? null
        readonly property real level: audio?.volume ?? 0
        implicitWidth: link.implicitWidth
        implicitHeight: link.implicitHeight
        anchors.verticalCenter: parent.verticalCenter

        Text {
            anchors.centerIn: parent
            text: !speaker.audio || speaker.audio.muted ? "󰝟"
                : speaker.level < 0.005 ? "󰕿" : speaker.level < 0.5 ? "󰖀" : "󰕾"
            color: !speaker.audio || speaker.audio.muted ? Theme.textDim : Theme.text
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
        }
        Hotspot {
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: ev => {
                if (ev.button === Qt.LeftButton) sys.soundRequested();
                else if (speaker.audio) speaker.audio.muted = !speaker.audio.muted;
            }
            onWheel: ev => sys.devices?.adjustOutput(ev.angleDelta.y)
        }
    }
    Glyph {
        id: link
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
    Glyph {
        visible: Theme.milk
        page: ""
        text: "󰒓"
        tone: SystemState.systemBusy ? Theme.accent : Theme.text
        // Works in steps: a glide would have the whole bar drawn anew all the time
        turn: work.at * 7.5
        Timer {
            id: work
            property int at: 0
            running: Theme.milk && SystemState.systemBusy
            interval: 100; repeat: true
            onTriggered: at = (at + 1) % 48
        }
    }
    // Room for the watermark gear at the end
    Item {
        visible: !Theme.milk
        implicitWidth: 40
        implicitHeight: 1
        height: link.implicitHeight     // not that of the pill, which takes its own from here
        Hotspot {
            id: gearArea
            lights: false        // the gear's outline is the cue
            onClicked: sys.clicked("")
        }
    }
}
