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
        lock:     { icon: Theme.milk ? "\uF023" : "󰌾", label: "lock the screen", danger: false, cmd: ["uwsm", "app", "--", Theme.scripts + "/lock-screen.sh"] },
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

    signal dismissed()                  // not confirmed: the owner closes it
    function open(a) { action = a; }
    function close() { action = ""; }
    function cancel() { dismissed(); }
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
            WlrLayershell.keyboardFocus: linger.on || Theme.liquid ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Arrival { id: way; z: 1; Component.onCompleted: open = Qt.binding(() => linger.on) }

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
                id: face
                anchors.fill: parent
                visible: !Theme.liquid
                focus: !Theme.liquid
                opacity: Theme.milk ? 1 : 0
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
                    color: Theme.milk ? Theme.sheetBg : Theme.scrim
                    MouseArea { anchors.fill: parent; onClicked: pc.cancel() }
                }

                // Milk: the sign itself, in its color, the word and what to do. Every line is
                // centred by its ink, the three of them by what is between top and bottom
                Loader {
                    anchors.fill: parent
                    active: Theme.milk
                    sourceComponent: Item {
                        id: milk
                        transform: Translate { y: 16 * way.lift }
                        // (still what it was while it leaves)
                        readonly property bool noted: pc.shown === "reboot" && pc.restartNote !== ""
                        readonly property real all: face0 + 72 + caps + 42 + hint.height + (noted ? 16 + note.height : 0)
                        readonly property real face0: Theme.lightBase ? 340 : 260     // what stands above the word
                        readonly property int caps: 50      // as high as its capitals: the line is the same with a p in it
                        function mid(w) { return Math.round((width - w) / 2 * Screen.devicePixelRatio) / Screen.devicePixelRatio; }
                        Item {
                            id: spot
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Math.round((parent.height - milk.all) / 2 - (260 - milk.face0) / 2)
                            width: 260; height: 260
                            scale: 0.6
                            Component.onCompleted: scale = 1
                            Behavior on scale { Spring { kind: "sheet" } }
                            TextMetrics { id: size; font { family: Theme.font; pixelSize: 200 } text: pc.shownAction.icon }
                            // In the light the color is behind the sign (ExitSign.qml)
                            Rectangle {
                                visible: Theme.lightBase
                                anchors.centerIn: parent
                                width: 340; height: 340; radius: 170
                                color: Theme.exitDisc(pc.shown)
                                scale: sign.scale
                            }
                            InkText {
                                id: sign
                                anchors.centerIn: parent
                                // As high as the others, however the font drew it
                                text: pc.shownAction.icon
                                color: Theme.exitSign(pc.shown)
                                font.pixelSize: Math.round((Theme.lightBase ? 170 : 260) * 200 / Math.max(1, size.tightBoundingRect.height, size.tightBoundingRect.width))
                                scale: (over.pressed ? 0.93 : over.containsMouse ? 1.07 : 1)
                                Behavior on scale { Spring { kind: "press" } }
                            }
                            MouseArea { id: over; anchors { fill: parent; margins: -40 } hoverEnabled: true; onClicked: pc.confirm() }
                        }
                        InkText {
                            id: word
                            x: milk.mid(width); y: spot.y + 130 + milk.face0 / 2 + 72
                            text: ({ lock: "Lock", logout: "Log out", suspend: "Sleep", reboot: "Restart", poweroff: "Power off" })[pc.shown] ?? ""
                            color: pc.shown === "lock" || Theme.lightBase ? Theme.headline : Theme.lean(Theme.leaving(pc.shown))
                            font { family: Theme.headFont; pixelSize: 68; bold: true }
                        }
                        InkText {
                            id: note
                            visible: milk.noted
                            x: milk.mid(width); y: word.y + milk.caps + 34
                            text: pc.restartNote
                            font { pixelSize: 24 }
                        }
                        InkText {
                            id: hint
                            x: milk.mid(width); y: (milk.noted ? note.y + note.height + 24 : word.y + milk.caps + 42)
                            text: "Enter to confirm  ·  Esc to cancel"
                            color: Theme.textDim
                            font { pixelSize: 23 }
                        }
                    }
                }

                ColumnLayout {
                    visible: !Theme.milk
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
