// A glyph in its place in a Sign: in the sign's tones, leaning after the pointer.
import QtQuick
Glyph {
    id: m
    property Item sign: { let p = parent; while (p && p.tone === undefined) p = p.parent; return p; }
    property real depth: 1
    property real dx: 0
    property real dy: 0
    color: sign?.tone ?? "white"; light: sign?.light ?? "white"
    strength: sign?.strength ?? 1; run: sign?.run ?? 0
    x: dx + 2.2 * depth * (sign?.px ?? 0)
    y: (sign?.head ?? 0) + dy + 1.4 * depth * (sign?.py ?? 0) - 1.5 * (sign?.live ?? 0)
}
