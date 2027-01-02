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
    // A single backdrop for all legends, including the auxiliary keys.
    // Held modifiers can still claim their own light above it.
    readonly property int glassRole: Plate.Dense

    required property KeyMap map
    readonly property real gap: 10
    readonly property real pitch: (width + gap) / 15
    readonly property real keyH: Math.min(126, (height - 76 - 4 * gap) / 5)
    implicitHeight: 5 * 126 + 4 * gap + 76

    Repeater {
        model: view.map.keys
        Plate {
            id: key
            readonly property bool skipGlassMap: !mod || (!held && !change.running)
            glassSelected: true
            glassRole: Plate.Dense
            required property var modelData
            readonly property string sign: modelData.key
            readonly property bool mod: view.map.mods.includes(sign)
            readonly property var entry: mod ? null : view.map.searching ? view.map.found.find(e => e.key === sign) ?? null : view.map.here[sign] ?? null
            readonly property bool held: mod && (view.map.searching ? view.map.found.length > 0 && view.map.found.every(e => e.mods.includes(sign)) : view.map.active.includes(sign))
            x: modelData.x * view.pitch
            y: modelData.y * (view.keyH + view.gap)
            width: modelData.w * view.pitch - view.gap
            height: modelData.h * (view.keyH + view.gap) - view.gap
            radius: Theme.slab(18)
            color: held ? Theme.fill : entry !== null || mod ? Theme.card : Qt.rgba(0, 0, 0, 0)
            Behavior on color { ColorAnimation { id: change; duration: Theme.animBase; easing.type: Easing.OutCubic } }
            scale: area.pressed ? 0.95 : 1
            Behavior on scale { Spring { kind: "press" } }
            HoverGlow { active: key.mod || key.entry !== null; onAccent: key.held }

            TextMetrics { id: ink; font: letter.font; text: letter.text }
            Text {
                id: letter
                // (a word and a letter stand on one line, and a drawn sign where the words below it begin)
                x: text.codePointAt(0) > 0x2000 ? 15 - ink.tightBoundingRect.x : 14; y: 40 - baselineOffset
                text: view.map.title(key.sign)
                color: key.held ? Theme.accentFg : key.entry !== null || key.mod ? Theme.text : Theme.trace(Theme.textDim, 0.24)
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.headFont; pixelSize: key.sign.length > 1 ? 19 : 28; bold: true }
            }
            Text {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 10; bottomMargin: 12 }
                height: 46
                verticalAlignment: Text.AlignBottom
                text: key.entry?.label ?? ""
                color: Theme.textDim
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 0.92
                // (a word that is longer than the key is wide gets smaller, and does not run to its edge)
                fontSizeMode: Text.Fit; minimumPixelSize: 10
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
        anchors { left: parent.left; right: parent.right }
        y: 5 * (view.keyH + view.gap) + 30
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
                    readonly property bool skipGlassMap: true
                    width: cap.implicitWidth + 24; height: 40
                    radius: Theme.slab(12)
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
