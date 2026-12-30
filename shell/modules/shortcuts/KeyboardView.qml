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
    // The widest row, in keys of one unit
    readonly property real units: 14.4
    readonly property real unit: (width - 13 * gap) / units
    readonly property real keyH: Math.min(176, (height - 76 - 4 * gap) / 5)
    implicitHeight: 5 * 150 + 4 * gap + 76

    function span(k) { return ({ ESC: 1.2, TAB: 1.5, "": 1.75, SHIFT: 2.2, CTRL: 1.5, SUPER: 1.5, ALT: 1.5, "⌫": 1.2 })[k] ?? 1; }
    // What fills a row up to its end
    function filler(row) {
        const i = row.indexOf("SPACE");
        return i >= 0 ? i : row.length - 1;
    }

    Column {
        spacing: view.gap
        Repeater {
            model: view.map.board
            Row {
                id: line
                required property var modelData
                readonly property int fill: view.filler(modelData)
                spacing: view.gap
                Repeater {
                    model: line.modelData
                    Plate {
                        id: key
                        required property string modelData
                        required property int index
                        readonly property bool mod: view.map.mods.includes(modelData)
                        readonly property bool blank: modelData === ""
                        readonly property var hits: view.map.searching ? view.map.found.filter(e => e.key === modelData) : []
                        readonly property var entry: mod || blank ? null : view.map.searching ? hits[0] ?? null : view.map.here[modelData] ?? null
                        readonly property bool held: mod && (view.map.searching ? view.map.found.length > 0 && view.map.found.every(e => e.mods.includes(modelData)) : view.map.active.includes(modelData))
                        width: index !== line.fill ? view.span(modelData) * view.unit
                            : view.width - (line.modelData.length - 1) * view.gap - line.modelData.reduce((n, k, i) => i === line.fill ? n : n + view.span(k), 0) * view.unit
                        height: view.keyH
                        radius: Theme.corner(18)
                        color: held ? Theme.fill : entry !== null || mod ? Theme.card : Qt.rgba(0, 0, 0, 0)
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        scale: area.pressed ? 0.95 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow { active: key.mod || key.entry !== null; onAccent: key.held }

                        Text {
                            x: 14; y: 12
                            text: view.map.title(key.modelData)
                            color: key.held ? Theme.accentFg : key.entry !== null || key.mod ? Theme.text : Theme.trace(Theme.textDim, 0.34)
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            font { family: Theme.headFont; pixelSize: key.modelData.length > 1 ? 19 : 28; bold: true }
                        }
                        Text {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 4; bottomMargin: 12 }
                            text: key.entry?.label ?? ""
                            color: Theme.textDim
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            lineHeight: 0.92
                            font { family: Theme.font; pixelSize: 14 }
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            enabled: key.mod
                            hoverEnabled: true
                            onClicked: view.map.pin(key.modelData)
                        }
                    }
                }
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
            model: view.map.searching ? [] : view.map.rest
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
