// GNOME-style level pill: the volume fills the pill itself.
// Click/drag sets the level, wheel steps, icon click mutes. The speaker's
// waves follow the level. With `expandable` the arrow on the right leads to
// the devices, and `device` names the one in use.
// The labels exist twice, once in the track's colors and once in the
// fill's, each masked to its own part of the pill by the fill's exact
// shape. Where the fill's edge runs through a glyph, the glyph splits
// right there instead of the whole label flipping color at a threshold.
// While it is dragged the hover light is out and the fill's right edge glows
// instead (EdgeGlow.qml).
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../../theme"
import "../../liquid"
import ".."

Plate {
    kind: "sunk"
    id: lp

    required property var node       // Pipewire node (sink or source)
    property real maxVol: 1.0
    property bool mic: false
    property string device: ""
    property bool expandable: false
    readonly property string glyph: mic ? (muted ? "󰍭" : "󰍬")
        : muted ? "󰝟" : vol < 0.005 ? "󰕿" : vol < 0.5 ? "󰖀" : "󰕾"
    signal expandClicked()
    readonly property real vol: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false

    Layout.fillWidth: true
    Layout.preferredHeight: 56
    radius: Theme.pill
    // Subtle track; the accent fill shows the level
    color: Theme.cardTrack
    clip: true

    function setFromX(x) {
        if (!lp.node?.audio) return;
        lp.node.audio.muted = false;
        const at = Theme.liquid ? (x - thread.x - 27) / (thread.width - 26) : x / lp.width;
        lp.node.audio.volume = Math.max(0, Math.min(1, at));
    }

    // Width of the level fill; the label masks follow the same value, so
    // the split always sits exactly on the fill's edge
    property real fillWidth: Math.min(1, lp.vol) * width
    // (held, it is where the pointer is)
    Behavior on fillWidth { enabled: !(Theme.milk && slider.pressed); NumberAnimation {
        duration: Theme.milk ? Theme.springs.smooth.ms : 80
        easing.type: Theme.milk ? Easing.BezierSpline : Easing.OutCubic
        easing.bezierCurve: Theme.springs.smooth.curve
    } }

    readonly property bool dragging: slider.pressed

    // Lights the track
    HoverGlow { reach: 170; active: !lp.dragging }

    // Glass: a thread with a bead between the icon and the number
    RowLayout {
        visible: Theme.liquid
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
        spacing: 16
        Morph {
            text: lp.glyph
            color: lp.muted ? Theme.textDim : Theme.text
            font { family: Theme.font; pixelSize: 28 }
            MouseArea {
                anchors { fill: parent; margins: -8 }
                onClicked: { if (lp.node?.audio) lp.node.audio.muted = !lp.node.audio.muted; }
            }
        }
        Thread {
            id: thread
            Layout.fillWidth: true
            value: Math.min(1, lp.vol)
            frozen: lp.muted
            held: slider.pressed
        }
        Text {
            Layout.preferredWidth: 60
            horizontalAlignment: Text.AlignRight
            text: Math.round(lp.vol * 100) + "%"
            color: lp.muted ? Theme.textDim : Theme.text
            font { family: Theme.font; pixelSize: Theme.islandFontSize; bold: true }
        }
        Text {
            visible: lp.expandable
            text: "󰅂"
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.islandFontSize }
        }
    }

    // Level fill (radius clamps itself on small widths)
    Plate {
        kind: "fill"
        visible: !Theme.clearType
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        width: lp.fillWidth
        radius: Theme.pill
        color: lp.muted ? Theme.surfaceAlt : Theme.accent
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        // The same light, going on across the fill
        HoverGlow { watch: lp; onAccent: !lp.muted; reach: 170; active: !lp.dragging }
        EdgeGlow {
            anchors.fill: parent
            on: lp.dragging
            edge: width
            tint: "#ffffff"
            strength: 0.9
        }
    }

    Loader {
        anchors.fill: parent
        active: Theme.milk
        sourceComponent: Tide {
            front: lp.fillWidth
            color: lp.muted ? Theme.card : Theme.fill
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }
    }

    // The fill's shape across the whole pill (same geometry as the fill,
    // rounded end included): the mask for both label layers
    Item {
        id: fillShape
        anchors.fill: parent
        visible: false
        layer.enabled: !Theme.clearType
        Rectangle {
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            width: lp.fillWidth
            radius: Theme.pill
        }
    }

    // The label layers: icon, level and chevron, once masked to the
    // track (onFill false) and once to the fill (onFill true)
    Repeater {
        model: [false, true]
        Item {
            id: labels
            required property bool modelData
            readonly property bool onFill: modelData
            // On the accent fill the labels take accentFg; a muted fill is
            // surfaceAlt, where the track's colors read fine
            readonly property bool accented: onFill && !lp.muted
            // (milk: cut straight at the edge, a mask would soften the type)
            x: Theme.milk && !onFill ? lp.fillWidth : 0
            width: !Theme.milk ? lp.width : onFill ? lp.fillWidth : lp.width - lp.fillWidth
            height: lp.height
            clip: Theme.milk
            visible: !Theme.liquid
            layer.enabled: !Theme.clearType
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: fillShape
                maskInverted: !labels.onFill
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            RowLayout {
                x: 20 - labels.x
                width: lp.width - 40
                height: lp.height
                spacing: 12
                Text {
                    text: lp.glyph
                    color: labels.accented ? Theme.accentFg : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.headFont; pixelSize: Theme.fontTitle }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !labels.onFill   // one mute target, not two
                        onClicked: { if (lp.node?.audio) lp.node.audio.muted = !lp.node.audio.muted; }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: lp.device
                    color: labels.accented ? Theme.accentFg : labels.onFill ? Theme.text : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                RollingText {
                    visible: Theme.milk
                    text: visible ? Math.round(lp.vol * 100) + "%" : ""
                    still: slider.pressed && slider.travelled
                    color: labels.accented ? Theme.accentFg : Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                }
                Text {
                    visible: !Theme.milk
                    text: Math.round(lp.vol * 100) + "%"
                    color: labels.accented ? Theme.accentFg : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                }
                // Integrated arrow to the devices (instead of a separate button)
                Text {
                    visible: lp.expandable
                    text: "󰅂"
                    color: labels.accented ? Theme.accentFg : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.islandFontSize }
                }
            }
        }
    }

    MouseArea {
        id: slider
        anchors.fill: parent
        anchors.leftMargin: 44
        anchors.rightMargin: Theme.liquid ? parent.width - thread.x - thread.width - 24 : 0   // the mute icon stays clickable
        property bool travelled: false      // it is dragged, not just clicked
        onPressed: ev => { travelled = false; lp.setFromX(44 + ev.x); }
        onPositionChanged: ev => { if (pressed) { travelled = true; lp.setFromX(44 + ev.x); } }
    }
    // Declared after the slider area: wins the clicks in the chevron zone
    MouseArea {
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 48
        enabled: lp.expandable
        onClicked: lp.expandClicked()
    }
    WheelHandler {
        onWheel: ev => {
            if (!lp.node?.audio) return;
            const step = ev.angleDelta.y > 0 ? 0.05 : -0.05;
            lp.node.audio.muted = false;
            lp.node.audio.volume =
                Math.max(0, Math.min(lp.maxVol, lp.node.audio.volume + step));
        }
    }
}
