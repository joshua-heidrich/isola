// What a whole is made of, as one rounded bar cut into segments (memory:
// used / cached / free; VRAM: used / free) with a legend underneath:
// dot, name, amount. Parts with `alpha` > 0 are accent at that strength,
// the rest is the quiet remainder.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../theme"
import ".."

ColumnLayout {
    id: comp

    property string title: ""
    property string caption: ""
    property var parts: []          // [{ label, value, alpha }]
    property real total: 1
    property var fmt: v => String(v)

    readonly property real gap: 4
    function tint(p) {
        return p.alpha > 0 ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, p.alpha)
            : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10);
    }

    spacing: 16

    RowLayout {
        Layout.fillWidth: true
        visible: comp.title !== ""
        Eyebrow { text: comp.title }
        Item { Layout.fillWidth: true }
        DimText { text: comp.caption }
    }

    ClippingRectangle {
        id: bar
        Layout.fillWidth: true
        implicitHeight: 24
        radius: Theme.corner(12)
        color: "transparent"

        Row {
            anchors.fill: parent
            spacing: comp.gap
            Repeater {
                model: comp.parts
                Rectangle {
                    required property var modelData
                    readonly property real share: Math.max(0, modelData.value) / Math.max(1, comp.total)
                    visible: width >= 1
                    width: Math.max(0, (bar.width - comp.gap * (comp.parts.length - 1)) * share)
                    height: bar.height
                    color: comp.tint(modelData)
                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0
        Repeater {
            model: comp.parts
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 10; implicitHeight: 10; radius: 5
                    color: comp.tint(modelData)
                }
                DimText { text: modelData.label }
                Text {
                    Layout.fillWidth: true
                    text: comp.fmt(modelData.value)
                    color: Theme.text
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                }
            }
        }
    }
}
