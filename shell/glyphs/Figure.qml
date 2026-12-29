// A line of type. Letters that change roll: the old one leaves upwards, the new
// one comes from below, one after the other. What does not fit dissolves.
import QtQuick
import "../theme"
Item {
    id: line
    property string text
    property color color: "white"
    property int size: 22
    property int weight: Font.Bold
    property bool centered: true
    property real room: 0                // 0: as long as it wants
    readonly property bool fixed: text.length < 9
    readonly property font face: Qt.font({ family: "Isola Grotesk", pixelSize: size, weight: weight, letterSpacing: size > 17 ? -0.02 * size : 0 })
    FontMetrics { id: fm; font: line.face }
    readonly property var at: { const o = [0]; if (fixed) for (const c of text) o.push(o[o.length - 1] + fm.advanceWidth(c)); return o; }
    readonly property real natural: fixed ? at[at.length - 1] : whole.implicitWidth
    readonly property real length: room > 0 ? Math.min(room, natural) : natural
    width: 0; height: 0
    Item {
        x: line.centered ? -line.length / 2 : 0
        y: -fm.height / 2
        Repeater {
            model: line.fixed ? line.text.length : 0
            Item {
                id: ch
                required property int index
                readonly property string now: line.text[index] ?? ""
                property string shown
                property string gone
                property real roll: 1
                Component.onCompleted: shown = now
                onNowChanged: { gone = shown; shown = now; if (gone !== "" && gone !== now) { roll = 0; turn.restart(); } }
                SequentialAnimation { id: turn; PauseAnimation { duration: 35 * ch.index } NumberAnimation { target: ch; property: "roll"; to: 1; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                x: line.at[index] ?? 0
                Behavior on x { enabled: ch.roll < 1; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Text { visible: ch.roll < 1; text: ch.gone; color: line.color; font: line.face; y: -0.6 * line.size * ch.roll; opacity: Math.max(0, 1 - 1.8 * ch.roll); scale: 1 - 0.2 * ch.roll }
                Text { text: ch.shown; color: line.color; font: line.face; y: 0.6 * line.size * (1 - ch.roll); opacity: Math.min(1, ch.roll); scale: 0.8 + 0.2 * ch.roll }
            }
        }
        Text {
            id: whole
            visible: !line.fixed
            text: line.fixed ? "" : line.text; textFormat: Text.PlainText
            width: line.room > 0 ? Math.min(implicitWidth, line.room) : implicitWidth
            elide: Text.ElideRight; color: line.color; font: line.face
        }
    }
}
