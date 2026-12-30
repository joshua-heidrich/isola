// =============================================================================
// Shortcuts as the keyboard itself: a key that does something with the modifiers
// that are held is a chip and says what, the others are only their letter. Hold
// Super, Shift, Ctrl or Alt, or click them. A search lights the keys it finds.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

Item {
    id: view

    required property KeyMap map
    readonly property real gap: 10
    readonly property real pitch: (width + gap) / 15
    readonly property real keyH: Math.min(176, (height - 76 - 4 * gap) / 5)
    implicitHeight: 5 * 150 + 4 * gap + 76

    Repeater {
        model: view.map.keys
        Plate {
            id: key
            required property var modelData
            readonly property string sign: modelData.key
            readonly property bool mod: view.map.mods.includes(sign)
            readonly property var entry: mod ? null : view.map.searching ? view.map.found.find(e => e.key === sign) ?? null : view.map.here[sign] ?? null
            readonly property bool held: mod && (view.map.searching ? view.map.found.length > 0 && view.map.found.every(e => e.mods.includes(sign)) : view.map.active.includes(sign))
            x: modelData.x * view.pitch
            y: modelData.y * (view.keyH + view.gap)
            width: modelData.w * view.pitch - view.gap
            height: modelData.h * (view.keyH + view.gap) - view.gap
            radius: Theme.corner(18)
            color: held ? Theme.fill : entry !== null || mod ? Theme.card : Qt.rgba(0, 0, 0, 0)
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            scale: area.pressed ? 0.95 : 1
            Behavior on scale { Spring { kind: "press" } }
            HoverGlow { active: key.mod || key.entry !== null; onAccent: key.held }

            Text {
                x: 14; y: 12
                text: view.map.title(key.sign)
                color: key.held ? Theme.accentFg : key.entry !== null || key.mod ? Theme.text : Theme.trace(Theme.textDim, 0.24)
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.headFont; pixelSize: key.sign.length > 1 ? 19 : 28; bold: true }
            }
            Text {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 4; bottomMargin: 12 }
                text: key.entry?.label ?? ""
                color: Theme.textDim
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                lineHeight: 0.92
                font { family: Theme.font; pixelSize: 13 }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                enabled: key.mod
                hoverEnabled: true
                onClicked: view.map.pin(key.sign)
            }
        }
    }

    // Keys that are not on it
    Flow {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 40
        spacing: 34
        clip: true
        Repeater {
            model: view.map.searching ? [] : view.map.aside
            Row {
                id: other
                required property var modelData
                spacing: 12
                height: 40
                Plate {
                    width: cap.implicitWidth + 24; height: 40
                    radius: Theme.corner(12)
                    color: Theme.card
                    Text {
                        id: cap
                        anchors.centerIn: parent
                        text: view.map.title(other.modelData.key)
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 16; bold: true }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: other.modelData.label
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: 16 }
                }
            }
        }
    }
}
