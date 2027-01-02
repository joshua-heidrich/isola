// =============================================================================
// Fullscreen modal scaffold shared by the Shortcuts and Activity sheets:
// an overlay-layer window with exclusive keyboard focus, a surface that
// fades in, the scrim (click = dismiss), and the centered sheet that eases
// in from slightly small, without overshoot, and swallows its own clicks.
// Children land inside the sheet. Escape emits `dismissed`; `focusRequested` fires once mapped
// and whenever the sheet body is clicked, so the owner can refocus its
// search field.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "../liquid"

PanelWindow {
    id: modal

    property int sheetWidth: 1200
    property int sheetHeight: modal.roomY - 160
    // A whole screen has its own scale: as large as the room allows
    readonly property real unit: !Theme.milk ? 1 : Math.max(1, Math.min(1.3, width / 2360, height / 1328))
    readonly property real roomX: width / unit
    readonly property real roomY: height / unit
    // Milk: all sheets begin at one height, whatever is in them. `headroom`: from there to the title
    property real headroom: 0
    readonly property real top: begin(sheetHeight)
    // (or at one of its own, for one that is all there and stands in the middle: a view of a sheet may, and another not)
    property real place: 124
    property bool placed: false
    property real there: placed ? 1 : 0
    Behavior on there { enabled: modal.open && way.words === 1; Spring { kind: "sheet" } }
    function begin(high) { return (1 - there) * (low ? 0.42 * (roomY - high + 2 * headroom) : 124) + there * place - headroom; }
    // One that fills less than most of the screen stands a little above its middle instead
    readonly property real tall: sheetHeight - 2 * headroom
    readonly property bool low: tall < 0.7 * roomY
    // From the sheet's lower end to that of the screen. A list in milk runs on to there:
    // there is nothing it could fade into, and cut off in the middle it would look broken
    readonly property real below: Theme.milk ? Math.max(0, roomY - top - sheetHeight) : 0
    property string sign: ""          // what it is about, for a look that draws it
    default property alias content: sheetBody.data
    // Milk: false while it is on its way out, for the window that stays that long (liquid/Linger.qml)
    property bool open: true
    signal dismissed()
    signal focusRequested()
    // Milk: another page of it (Arrival.qml)
    function turn() { way.turn(); }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: open ? null : nothing
    Region { id: nothing }
    onOpenChanged: if (open) focusRequested()

    Item {
        id: surface
        anchors.fill: parent
        focus: true
        opacity: Theme.milk ? 1 : 0
        Component.onCompleted: {
            opacity = 1;
            modal.focusRequested();
        }
        Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Escape) { modal.dismissed(); ev.accepted = true; }
        }

        // Scrim; a click outside the sheet dismisses. Milk: the whole screen is the pane
        Rectangle {
            anchors.fill: parent
            color: Theme.milk ? Theme.sheetBg : Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: modal.dismissed() }
        }

        Rectangle {
            anchors.centerIn: parent
            // (from the height it has right now: from the one it is going to have, its upper end would jump)
            anchors.verticalCenterOffset: Theme.milk ? modal.unit * (modal.begin(height) + (height - modal.roomY) / 2) : 0
            width: modal.sheetWidth
            height: modal.sheetHeight
            // Only once it is open: the window gets its real size a moment
            // after it appears, and the sheet must not grow into that
            // (milk is opaque from the first frame on: there it is open once what is on it has come)
            Behavior on height { enabled: Theme.milk ? modal.open && way.words === 1 : surface.opacity === 1; Spring { kind: "sheet" } }
            radius: Theme.islandRadius
            color: Looks.current?.panel || Theme.milk ? "transparent" : Theme.sheetBg
            clip: !Theme.milk

            // Arrives from slightly small, like the power confirm, no overshoot
            property real arrival: Theme.milk ? 1 : 0.94
            scale: arrival * modal.unit * (Theme.milk ? way.near : 1)
            Component.onCompleted: arrival = 1
            Behavior on arrival { Spring { kind: "sheet" } }
            Backing { sign: modal.sign; sheet: true; full: Qt.size(modal.sheetWidth, modal.sheetHeight); radius: parent.radius }

            // Swallow clicks so only the scrim dismisses
            MouseArea { anchors.fill: parent; onClicked: modal.focusRequested() }

            Item {
                id: sheetBody
                anchors.fill: parent
            }
        }
    }

    // Milk: is somebody at it? (Theme.attended)
    HoverHandler {
        enabled: Theme.milk
        property point last
        // (it also changes when something else was laid out under the pointer)
        onPointChanged: {
            const p = point.scenePosition;
            if (p.x === last.x && p.y === last.y) return;
            last = p; Theme.attended = true; rest.restart();
        }
    }
    Timer {
        id: rest
        interval: 1500
        running: Theme.milk
        onTriggered: Theme.attended = false
        Component.onDestruction: Theme.attended = true
    }

    property alias glassBox: way.glassBox
    property alias glassStrength: way.glassStrength
    readonly property real magnification: way.near
    Arrival {
        id: way
        glassRoots: modal.sign !== "" ? [sheetBody] : []
        Component.onCompleted: open = Qt.binding(() => modal.open)
    }
}
