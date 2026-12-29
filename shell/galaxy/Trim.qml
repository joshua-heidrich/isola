// A surface in an island: a plate of the hull. What is on is lit from inside.
import QtQuick
import "Mat.js" as M
Item {
    id: trim
    property Item plate
    readonly property real r: Math.min(plate?.radius ?? 0, height / 2)
    readonly property string kind: plate?.kind ?? ""
    readonly property real on: plate?.strong ?? 0
    readonly property color c: plate?.color ?? "transparent"
    readonly property real a: Math.min(1, 4 * c.a)
    visible: a > 0 && height > 12
    Rectangle { visible: trim.kind !== "fill"; anchors.fill: parent; radius: trim.r; color: "transparent"; antialiasing: true; border { width: 1; color: M.alpha(trim.on > 0.5 ? Qt.lighter(trim.c, 1.35) : trim.kind === "sunk" ? "#1a2632" : "#3b5066", (trim.on > 0.5 ? 1 : 0.85) * trim.a) } }
    Rectangle { visible: trim.kind === ""; x: trim.r + 1; y: 1; width: Math.max(0, parent.width - 2 * trim.r - 2); height: 1; color: M.alpha("#e4f6ff", (trim.on > 0.5 ? 0.75 : 0.20) * trim.a) }
    Rectangle { visible: trim.kind === "sunk"; x: 1; y: 1; width: parent.width - 2; height: Math.min(7, parent.height / 3); radius: Math.max(0, trim.r - 1); gradient: Gradient { GradientStop { position: 0; color: M.alpha("#000000", 0.5 * trim.a) } GradientStop { position: 1; color: "transparent" } } }
    // The end of a filled track, and its cells
    Rectangle { visible: trim.kind === "fill" && parent.height > 20 && parent.width > 8; x: parent.width - 3; width: 3; height: parent.height; radius: 1; color: "#f2fbff" }
    Rectangle { visible: trim.kind === "" && parent.width > 120 && parent.height > 40; x: 0; y: parent.height * 0.3; width: 2; height: parent.height * 0.4; color: M.beam.lit; opacity: (trim.on > 0.5 ? 1 : 0.55) * trim.a }
}
