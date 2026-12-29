// =============================================================================
// Global confirmation for the power actions (lock / log out / suspend /
// reboot / poweroff). Fullscreen overlay in the middle of the screen: the
// action's icon lands huge and centered on a dark scrim; clicking it (or
// Enter) confirms, Esc or a click anywhere else cancels. Destructive
// actions get the danger color, the rest the accent.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../liquid"
import "../scenes"

Scope {
    id: pc

    // One of the keys below, or "" when hidden
    property string action: ""
    property string restartNote: ""     // what a restart brings, when an update waits for it
    readonly property var actions: ({
        lock:     { icon: "󰌾", label: "lock the screen", danger: false, cmd: ["uwsm", "app", "--", Theme.scripts + "/lock-screen.sh"] },
        // uwsm-aware: `uwsm stop` in the managed session, compositor exit otherwise
        logout:   { icon: "󰗽", label: "log out", danger: false,
                    cmd: [Theme.scripts + "/session-logout.sh"] },
        suspend:  { icon: "󰤄", label: "suspend", danger: false, cmd: ["systemctl", "suspend"] },
        reboot:   { icon: "󰜉", label: "restart", danger: true, cmd: ["systemctl", "reboot"] },
        poweroff: { icon: "󰐥", label: "power off", danger: true, cmd: ["systemctl", "poweroff"] }
    })
    readonly property var current: actions[action] ?? actions.poweroff

    // What stands there, also while it leaves
    property string shown: ""
    readonly property var shownAction: actions[shown] ?? actions.poweroff
    onActionChanged: if (action !== "") shown = action
    Linger { id: linger; on: pc.action !== "" }

    function open(a) { action = a; }
    function cancel() { action = ""; }
    function confirm() {
        const cmd = current.cmd;
        action = "";
        Quickshell.execDetached(cmd);
    }

    LazyLoader {
        active: linger.live

        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "power-confirm"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            // Glass: a scene, the sign grows out of the middle of the desk
            QtObject {
                id: place
                readonly property var owner: pc
                property bool started: false
                readonly property bool expanded: started && pc.action !== ""
                readonly property rect originRect: Qt.rect(win.width / 2 - 20, win.height / 2 - 20, 40, 40)
                function close() { pc.cancel(); }
            }
            Loader {
                anchors.fill: parent
                focus: true
                active: Theme.liquid
                sourceComponent: Item {
                    Focus { amount: place.expanded ? 1 : 0; Behavior on amount { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
                    ConfirmScene { panel: place }
                    Component.onCompleted: Qt.callLater(() => place.started = true)
                }
            }

            Item {
                anchors.fill: parent
                visible: !Theme.liquid
                focus: !Theme.liquid
                opacity: 0
                Component.onCompleted: {
                    opacity = 1;
                    if (!Theme.liquid) forceActiveFocus();
                }
                Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

                Keys.onPressed: ev => {
                    if (ev.key === Qt.Key_Escape) pc.cancel();
                    else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) pc.confirm();
                    ev.accepted = true;
                }

                Focus {
                    Component.onCompleted: amount = 1
                    Behavior on amount { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
                }
                // Dark scrim; clicking it means "not confirmed"
                Rectangle {
                    anchors.fill: parent
                    color: Theme.scrim
                    MouseArea { anchors.fill: parent; onClicked: pc.cancel() }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 22

                    // Outer item pops in from small, the inner circle keeps
                    // its own press/hover scale
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 170
                        implicitHeight: 170
                        scale: 0.5
                        Component.onCompleted: scale = 1
                        Behavior on scale { Spring { kind: "sheet" } }

                        Plate {
                            anchors.fill: parent
                            radius: Theme.pill
                            color: pc.current.danger ? Theme.dangerFill : Theme.fill
                            scale: confirmArea.pressed ? 0.9
                                : (confirmArea.containsMouse ? 1.06 : 1)
                            Behavior on scale { Spring { kind: "press" } }

                            Text {
                                anchors.centerIn: parent
                                text: pc.current.icon
                                color: pc.current.danger ? Theme.dangerFg : Theme.accentFg
                                font { family: Theme.headFont; pixelSize: Theme.liquid ? 150 : 72; weight: Theme.liquid ? Font.Bold : Font.Normal }
                            }
                            MouseArea {
                                id: confirmArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: pc.confirm()
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Click again to " + pc.current.label
                        color: Theme.scrimInk
                        font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        visible: pc.action === "reboot" && text !== ""
                        text: pc.restartNote
                        color: Theme.scrimInk
                        font { family: Theme.font; pixelSize: Theme.islandFontSize }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Esc or click elsewhere to cancel"
                        color: Theme.scrimInkDim
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
                    }
                }
            }
        }
    }
}
