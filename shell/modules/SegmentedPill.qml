// =============================================================================
// One choice out of a few, as an iOS-style segmented control: a quiet track
// with an accent capsule that glides to the chosen segment. A segment is
// { key, label } with an optional `icon` (glyph) or `logo` (SVG, recolored).
// The owner holds the state: `current` is a key, `picked` asks for another.
// `tall`: the logo stands above its label, for narrow segments.
// =============================================================================
import QtQuick
import QtQuick.Effects
import "../theme"
import "../liquid"

Plate {
    kind: "sunk"
    id: seg

    property var options: []            // [{ key, label, icon?, logo? }]
    property string current: ""
    property int fontPx: Theme.fontCaption
    property bool tall: false
    property bool quiet: false         // the choice in gray instead of the accent
    signal picked(string key)

    readonly property int index: options.findIndex(o => o.key === current)
    readonly property real cell: (width - 2 * inset) / Math.max(1, options.length)
    readonly property int inset: 4

    implicitHeight: tall ? 180 : 52
    radius: tall ? Theme.slab(20) : Theme.pill
    color: Theme.veil(Theme.textDim, 0.10)

    HoverGlow { reach: 150 }

    Plate {
        id: thumb
        // Appears in place, glides from then on
        property bool settled: false
        Component.onCompleted: Qt.callLater(() => settled = true)
        y: seg.inset
        // Milk: a piece of clear glass that runs over: its front leaves at once, its end follows. What is seen
        // through it stays where it is
        readonly property real to: seg.inset + Math.max(0, seg.index) * seg.cell
        property real rear: to
        property real front: to + seg.cell
        readonly property bool glides: settled && seg.visible
        Behavior on rear { id: heel; enabled: thumb.glides && Theme.milk; Spring { kind: heel.targetValue > thumb.rear ? "opening" : "snappy" } }
        Behavior on front { id: toe; enabled: thumb.glides && Theme.milk; Spring { kind: toe.targetValue > thumb.front ? "snappy" : "opening" } }
        x: Theme.milk ? rear : to
        width: Theme.milk ? Math.max(Math.min(height, seg.cell), front - rear) : seg.cell
        height: seg.height - 2 * seg.inset
        radius: seg.tall ? Math.max(0, seg.radius - seg.inset) : Theme.pill
        color: seg.quiet ? Theme.veil(Theme.text, 0.16) : Theme.fill
        opacity: seg.index >= 0 ? 1 : 0
        Behavior on x { enabled: thumb.glides && !Theme.milk; Spring { kind: "snappy" } }
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        // (milk: that of the whole pill lies below it already, and type on two of them is not read)
        HoverGlow { watch: seg; onAccent: !seg.quiet; reach: 150; active: !Theme.milk }
        // Glass: no capsule, a stroke of glass under the choice
        Underline { host: thumb; tone: seg.quiet ? Theme.text : Theme.accent; reach: 0.34 * thumb.width }
    }

    Row {
        anchors.fill: parent
        anchors.margins: seg.inset
        Repeater {
            model: seg.options
            Item {
                id: opt
                required property var modelData
                required property int index
                readonly property bool on: index === seg.index
                readonly property color ink: seg.quiet ? (on ? Theme.text : Theme.textDim)
                    : on ? Theme.accentFg : Theme.idle
                width: seg.cell
                height: parent.height
                scale: area.pressed ? 0.94 : 1
                Behavior on scale { Spring { kind: "press" } }

                Grid {
                    anchors.centerIn: parent
                    columns: seg.tall ? 1 : 2
                    spacing: seg.tall ? 16 : 10
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter
                    Item {
                        visible: !!(opt.modelData.icon || opt.modelData.logo)
                        width: seg.tall ? 44 : 22
                        height: width
                        Image {
                            id: logo
                            anchors.fill: parent
                            visible: false
                            source: opt.modelData.logo ?? ""
                            sourceSize: seg.tall ? Qt.size(88, 88) : Qt.size(44, 44)
                            fillMode: Image.PreserveAspectFit
                        }
                        MultiEffect {
                            anchors.fill: parent
                            source: logo
                            visible: !!opt.modelData.logo
                            colorization: 1
                            colorizationColor: Qt.rgba(opt.ink.r, opt.ink.g, opt.ink.b, 1)
                            opacity: opt.ink.a
                            Behavior on colorizationColor { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !opt.modelData.logo
                            text: opt.modelData.icon ?? ""
                            color: opt.ink
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            font { family: Theme.font; pixelSize: seg.tall ? 40 : 20 }
                        }
                    }
                    Text {
                        text: opt.modelData.label
                        color: opt.ink
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        font { family: Theme.font; pixelSize: seg.fontPx; bold: true }
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    onClicked: if (!opt.on) seg.picked(opt.modelData.key)
                }
            }
        }
    }
}
