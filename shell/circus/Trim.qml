// A surface in an island: a painted board with a brass edge; what is on is
// striped like the tent.
import QtQuick
import Quickshell.Widgets
import "Mat.js" as M
Item {
    id: trim
    property Item plate
    readonly property real r: Math.min(plate?.radius ?? 0, height / 2)
    readonly property string kind: plate?.kind ?? ""
    readonly property real on: plate?.strong ?? 0
    readonly property color c: plate?.color ?? "transparent"
    readonly property real a: Math.min(1, 4 * c.a)
    visible: a > 0 && height > 9
    // Stripes: on what is on, and along a filled track like on a barber's pole
    ClippingRectangle { visible: (trim.on > 0.5 || trim.kind === "fill") && trim.width < 700; anchors.fill: parent; radius: trim.r; color: "transparent"
        Repeater { model: parent.visible ? Math.min(40, Math.ceil((trim.width + trim.height) / 22)) : 0; Rectangle { required property int index; x: index * 22 - trim.height * 0.36; y: -trim.height * 0.5; width: 10; height: trim.height * 2; rotation: 20; antialiasing: true; color: "white"; opacity: 0.13 } } }
    Rectangle { visible: trim.kind !== "fill"; anchors.fill: parent; radius: trim.r; color: "transparent"; antialiasing: true; border { width: trim.on > 0.5 ? 1.6 : 1; color: M.alpha(trim.kind === "sunk" ? M.brass.lo : trim.on > 0.5 ? "#fff0b0" : M.brass.mid, (trim.on > 0.5 ? 1 : trim.kind === "sunk" ? 0.7 : 0.55) * trim.a) } }
    Bulbs { visible: trim.on > 0.5 && trim.kind === "" && trim.height > 44 && trim.width > 60 && trim.width < 420; anchors.fill: parent; r: trim.r; inset: 4.6; size: 2.4; gap: 11; dim: "#90fff2d6"; lit: "#ffffff" }
    Rectangle { visible: trim.kind === "sunk"; x: 1; y: 1; width: parent.width - 2; height: Math.min(6, parent.height / 3); radius: Math.max(0, trim.r - 1); gradient: Gradient { GradientStop { position: 0; color: M.alpha("#000000", 0.4 * trim.a) } GradientStop { position: 1; color: "transparent" } } }
}
