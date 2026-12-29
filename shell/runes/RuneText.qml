// A line in the alphabet of the runes, `size` pixels high. A letter that
// changes burns out and the new one rises. What does not fit dissolves at the
// end. Anything the alphabet lacks is set in the shell's font instead.
import QtQuick
import QtQuick.Shapes
import "../theme"
import "Runes.js" as Runes
Item {
    id: line
    property string text
    property color color: "white"
    property real size: 20
    property bool centered: true
    property real room: 0                // 0: as long as it wants
    property real gap: (small ? 0.2 : 0.15) * size
    readonly property bool small: size < 17
    readonly property var cut: small ? Runes.small : Runes.display
    readonly property string plain: text.replace(/ß/g, "ss").replace(/[’‘`´]/g, "'").replace(/[—]/g, "–").normalize("NFD")
        .replace(/([^aouAOU])\u0308/g, "$1").replace(/[\u0300-\u0307\u0309-\u036f]/g, "").normalize("NFC").toUpperCase()
    readonly property bool known: { for (const c of plain) if (!cut[c]) return false; return true; }
    // Where each letter starts; the last entry is the length
    readonly property var at: { const o = [0]; for (const c of plain) o.push(o[o.length - 1] + (known ? cut[c].w * size / 100 + gap : 0)); return o; }
    readonly property real natural: known ? Math.max(0, at[at.length - 1] - gap) : other.implicitWidth
    readonly property real length: room > 0 ? Math.min(room, natural) : natural
    width: 0; height: 0
    Item {
        x: line.centered ? -line.length / 2 : 0
        y: -line.size / 2
        Repeater {
            model: line.known ? line.plain.length : 0
            Item {
                id: ch
                required property int index
                readonly property string now: line.plain[index] ?? " "
                property string shown
                property real rise: 0
                Component.onCompleted: shown = now
                onNowChanged: if (line.plain.length < 7) change.restart(); else shown = now
                SequentialAnimation { id: change
                    NumberAnimation { target: ch; property: "rise"; to: -1; duration: 130; easing.type: Easing.InCubic }
                    ScriptAction { script: { ch.shown = ch.now; ch.rise = 1; } }
                    NumberAnimation { target: ch; property: "rise"; to: 0; duration: 340; easing.type: Easing.OutCubic } }
                x: line.at[index] ?? 0
                y: 0.22 * line.size * rise
                readonly property real over: line.natural > line.length + 1 ? Math.max(0, Math.min(1, (line.length - x - 4) / (2.6 * line.size))) : 1
                opacity: (1 - Math.abs(rise)) * over
                visible: opacity > 0
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { scale: Qt.size(line.size / 100, line.size / 100); strokeWidth: -1; fillColor: line.color; PathSvg { path: line.cut[ch.shown]?.d ?? "" } }
                }
            }
        }
        Text {
            id: other
            visible: !line.known
            y: (line.size - height) / 2
            width: line.room > 0 ? Math.min(implicitWidth, line.room) : implicitWidth
            elide: Text.ElideRight; textFormat: Text.PlainText
            text: line.known ? "" : line.text
            color: line.color
            font { family: Theme.font; pixelSize: line.size * 1.15; weight: Font.Medium }
        }
    }
}
