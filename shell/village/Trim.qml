// A surface in an island: a panel let into the frame. Quiet ones have a gilded
// hairline, what is on is a plate of gold, tracks are grooves.
import QtQuick
import "../theme"
import "Mat.js" as M
Item {
    id: trim
    property Item plate
    readonly property real r: Math.min(plate?.radius ?? 0, height / 2)
    readonly property string kind: plate?.kind ?? ""
    readonly property real on: plate?.strong ?? 0
    readonly property real a: Math.min(1, 4 * (plate?.color.a ?? 0))
    visible: a > 0 && height > 12
    Rectangle { visible: trim.kind !== "fill"; anchors.fill: parent; radius: trim.r; color: "transparent"; antialiasing: true; border { width: 1; color: M.alpha(trim.on > 0.5 ? "#5a3510" : Theme.lightBase ? "#7a4e18" : "#0c0602", (Theme.lightBase ? 0.55 : 0.8) * trim.a) } }
    Rectangle { visible: trim.kind !== "fill"; anchors.fill: parent; anchors.margins: 1; radius: Math.max(0, trim.r - 1); color: "transparent"; antialiasing: true; border { width: 1; color: M.alpha(trim.on > 0.5 ? "#fff3c8" : trim.kind === "sunk" ? "#000000" : M.gold.lit, (trim.on > 0.5 ? 0.75 : trim.kind === "sunk" ? 0.25 : Theme.lightBase ? 0.55 : 0.34) * trim.a) } }
    Rectangle { visible: trim.kind === "sunk"; x: 1; y: 1; width: parent.width - 2; height: Math.min(8, parent.height / 3); radius: Math.max(0, trim.r - 1); gradient: Gradient { GradientStop { position: 0; color: M.alpha("#000000", 0.4 * trim.a) } GradientStop { position: 1; color: "transparent" } } }
    // The knob of a slider
    Rectangle { visible: trim.kind === "fill" && parent.height > 20 && parent.width > 18; x: parent.width - 7; width: 7; height: parent.height; radius: 2; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.5; color: M.gold.lit } GradientStop { position: 1; color: M.gold.lo } } }
}
