// A surface in an island (theme/Plate.qml): flat, lit a little from above. One
// that names an emblem carries it large in its corner, cut by the edge, instead
// of a small one beside its words.
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../theme"
import "../tiles/Tones.js" as Tones
Item {
    id: trim
    property Item plate
    readonly property color c: plate?.color ?? "transparent"
    readonly property real on: plate?.strong ?? 0
    readonly property string kind: plate?.kind ?? ""
    readonly property bool disc: plate?.disc ?? false
    readonly property string emblem: plate?.emblem ?? ""
    readonly property string at: plate?.emblemAt ?? "right"
    readonly property real lit: plate?.emblemLit ?? 0
    readonly property real r: Math.min(plate?.radius ?? 0, height / 2)
    visible: c.a > 0

    Rectangle {
        visible: trim.kind !== "sunk" && trim.kind !== "fill"
        anchors.fill: parent; radius: trim.r; antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (Theme.lightBase ? 0.34 : 0.055) + 0.10 * trim.on) }
            GradientStop { position: 0.6; color: "#00ffffff" }
        }
    }
    Loader {
        anchors.fill: parent
        active: trim.emblem !== ""
        sourceComponent: ClippingRectangle {
            id: hole
            radius: trim.r
            color: "transparent"
            readonly property bool near: trim.plate?.near ?? false
            readonly property real tall: trim.at === "center" ? 1.02 * trim.height : Math.min(118, 1.22 * trim.height)
            // Kept once drawn: gone towards the foot, like the glyphs of the bar
            Item {
                id: art
                width: hole.tall * 1.2; height: hole.tall * 1.2
                x: trim.at === "left" ? -0.13 * width : trim.at === "center" ? (trim.width - width) / 2 : trim.width - 0.86 * width
                y: (trim.height - height) / 2 + (trim.at === "center" ? -0.13 : 0.02) * trim.height
                scale: hole.near ? 1.07 : 1
                rotation: trim.at === "center" ? 0 : -7 + (hole.near ? 4 : 0)
                Behavior on scale { Spring { kind: "pop" } }
                Behavior on rotation { Spring { kind: "pop" } }
                opacity: (trim.on > 0.5 ? 0.5 : Theme.lightBase ? 0.42 : 0.40) + 0.5 * trim.lit + (hole.near ? 0.12 : 0)
                Behavior on opacity { NumberAnimation { duration: 260 } }
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: shade; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                Text {
                    anchors.centerIn: parent
                    text: trim.emblem
                    font { family: Theme.font; pixelSize: hole.tall }
                    color: trim.on > 0.5 ? Theme.accentFg : Theme.accent
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
            Item { id: shade; visible: false; layer.enabled: true; width: art.width; height: art.height
                Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.25; color: "white" } GradientStop { position: 0.85; color: "#2cffffff" } } } }
        }
    }
}
