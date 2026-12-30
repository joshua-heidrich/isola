// =============================================================================
// Position in a song, to look at and to drag: a full round bar that grows
// under the pointer. It flows instead of stepping once a second, runs quickly
// to a new place after a jump, and pales while the music rests. Like the
// volume sliders it is lit where the pointer is, and while it is dragged its
// front edge glows instead (EdgeGlow.qml).
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Item {
    id: bar

    property real position: 0           // seconds, read about once a second
    property real length: 0
    property bool playing: false
    property bool able: true            // can be dragged
    property real mag: 1                // glass: how much larger than in an island
    readonly property bool dragging: held >= 0
    // Where it stands for the reader: under the pointer while dragging
    readonly property real time: dragging ? held * length : position
    signal moved(real seconds)

    property real held: -1              // 0..1 while dragging
    readonly property real target: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0
    property real flow: 0
    // The player's next reading is a second away: be there by then
    onTargetChanged: {
        const jump = Math.abs(target - flow) * length > 2.5;
        glide.stop();
        // Under glass a running animation has the whole surface drawn with every refresh:
        // where a second is hardly a pixel, a step does as well
        if (!jump && Theme.clearType && Math.abs(target - flow) * width < 3) { flow = target; return; }
        glide.duration = jump ? 260 : 1000;
        glide.easing.type = jump ? Easing.OutCubic : Easing.Linear;
        glide.to = target;
        glide.start();
    }
    onPlayingChanged: if (!playing) glide.stop()
    Component.onCompleted: { glide.stop(); flow = target; }
    NumberAnimation { id: glide; target: bar; property: "flow" }

    readonly property bool hot: area.containsMouse || area.pressed
    implicitHeight: 20 * mag

    // Glass: a thread with a bead that only comes up to be taken
    Thread {
        visible: Theme.liquid
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        value: bar.dragging ? bar.held : bar.flow
        lively: bar.dragging
        held: bar.dragging
        height: 34 * bar.mag
        thick: (bar.dragging ? 4 : 3) * bar.mag
        r: (bar.dragging ? 12 : bar.hot && bar.able ? 10 : 6) * bar.mag
        opacity: bar.playing || bar.hot ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: 2 * Theme.animSheet; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        visible: !Theme.liquid
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: bar.hot && bar.able ? 18 : 10
        Behavior on height { Spring { kind: "snappy" } }
        radius: Theme.pill
        color: Theme.milk ? Theme.cardTrack : Theme.trace(Theme.text, 0.16)

        HoverGlow { watch: bar; reach: 110; active: bar.able && !bar.dragging && !Theme.milk }     // (milk: the bar itself grows, and is type)

        Rectangle {
            height: parent.height
            width: Math.max(height, (bar.dragging ? bar.held : bar.flow) * parent.width)
            radius: Theme.pill
            color: Theme.accent
            opacity: bar.playing || bar.hot ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: 2 * Theme.animSheet; easing.type: Easing.OutCubic } }
            HoverGlow { watch: bar; onAccent: true; reach: 110; active: bar.able && !bar.dragging && !Theme.milk }     // (milk: the bar itself grows, and is type)
            EdgeGlow { anchors.fill: parent; on: bar.dragging; edge: width; inner: 8; tint: "#ffffff"; strength: 0.9 }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        enabled: bar.able
        function to(x) { bar.held = Math.max(0, Math.min(1, (x - 4) / bar.width)); }
        onPressed: ev => to(ev.x)
        onPositionChanged: ev => { if (pressed) to(ev.x); }
        onCanceled: bar.held = -1
        onReleased: {
            const at = bar.held;
            glide.stop();
            bar.flow = at;             // stays where it was let go
            bar.held = -1;
            bar.moved(at * bar.length);
        }
    }
}
