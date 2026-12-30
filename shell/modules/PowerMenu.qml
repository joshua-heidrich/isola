// =============================================================================
// Power menu (Dynamic Island from the system pill; also SUPER+ESC):
// lock / log out / suspend / restart / power off.
// Navigation: arrow keys + Enter; Escape closes (IslandPanel).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"
import "../scenes"

IslandPanel {
    id: menu
    sign: "power"
    scene: Component { PowerScene { panel: menu } }

    panelWidth: 640
    panelHeight: 176
    cascade: row
    focusTarget: content

    onAboutToOpen: content.selected = 0

    // Every action confirms via the global PowerConfirm overlay, which
    // also owns the commands (see PowerConfirm.qml)
    signal confirmRequested(string action)

    readonly property var actions: [
        { icon: "󰌾", label: "Lock",      action: "lock" },
        { icon: "󰗽", label: "Log out",   action: "logout" },
        { icon: "󰤄", label: Theme.milk ? "Sleep" : "Suspend",   action: "suspend" },
        { icon: "󰜉", label: "Restart",   action: "reboot" },
        { icon: "󰐥", label: "Power off", action: "poweroff" }
    ]

    function run(action) {
        close();
        confirmRequested(action.action);
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true

        property int selected: 0

        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Left || ev.key === Qt.Key_H) {
                selected = (selected + menu.actions.length - 1) % menu.actions.length;
            } else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_L) {
                selected = (selected + 1) % menu.actions.length;
            } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                menu.run(menu.actions[selected]);
            } else {
                return;
            }
            ev.accepted = true;
        }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 34

            Repeater {
                model: menu.actions

                ColumnLayout {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: content.selected === index
                    readonly property bool danger: index >= 3
                    readonly property color tone: Theme.leaving(modelData.action)
                    spacing: 10

                    // Circular button: quiet track when idle, accent/danger
                    // fill with a spring when selected
                    Plate {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 66
                        implicitHeight: 66
                        radius: Theme.pill
                        color: Theme.milk && btn.isSelected
                            ? (btn.modelData.action !== "lock" ? Theme.says(btn.tone) : Theme.lightBase ? Theme.chip : Theme.chosen)
                            : btn.isSelected
                            ? (btn.danger ? Theme.dangerFill : Theme.fill)
                            : Theme.veil(Theme.textDim, 0.10)
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        scale: pmArea.pressed ? 0.88 : (btn.isSelected ? 1.08 : 1)
                        Behavior on scale { Spring { kind: "press" } }

                        Text {
                            anchors.centerIn: parent
                            text: btn.modelData.icon
                            // Milk: a breath of its color, and all of it as the ground once chosen
                            // (in the dark it keeps that color: the material inks it dark there, and on the way to
                            // `onDye` it would turn white first)
                            color: Theme.milk ? (!btn.isSelected || !Theme.lightBase && btn.modelData.action !== "lock" ? Theme.blend(Theme.text, btn.tone, Theme.lightBase ? 0.4 : 0.65)
                                    : btn.modelData.action === "lock" ? Theme.text : Theme.onDye)
                                : btn.isSelected
                                ? (btn.danger ? Theme.dangerFg : Theme.accentFg)
                                : Theme.idle
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            font.pixelSize: Theme.liquid ? 58 : 28
                            font.family: Theme.font
                        }

                        MouseArea {
                            id: pmArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: content.selected = btn.index
                            onClicked: menu.run(btn.modelData)
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: btn.modelData.label
                        color: btn.isSelected ? Theme.text : Theme.textDim
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        font.pixelSize: Theme.fontEyebrow
                        font.family: Theme.font
                        font.bold: btn.isSelected
                    }
                }
            }
        }
    }
}
