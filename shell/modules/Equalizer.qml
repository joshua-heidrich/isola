// =============================================================================
// Three bars that dance while something plays. Under glass they step, twenty
// times a second: a running animation makes the whole surface be drawn again
// with every refresh of the screen, whatever its size.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: eq

    property bool playing: false
    property real gap: 2
    property real low: 4
    property var peaks: [11, 15, 11]
    property var rise: [300, 370, 440]      // ms up
    property var fall: [340, 390, 440]      // and down again
    property color color: Theme.accent
    implicitWidth: 3 * 3 + 2 * gap
    implicitHeight: 16

    readonly property bool stepping: Theme.clearType
    property int now: 0
    Timer { interval: 50; repeat: true; running: eq.playing && eq.visible && eq.stepping; onTriggered: eq.now += interval }
    // the same curve the animation takes: in and out, quadratic
    function heightAt(i, ms) {
        const cycle = rise[i] + fall[i], at = ms % cycle;
        const t = at < rise[i] ? at / rise[i] : 1 - (at - rise[i]) / fall[i];
        return low + (peaks[i] - low) * (t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t));
    }

    Repeater {
        model: 3
        Rectangle {
            id: bar
            required property int index
            property real swing: eq.low
            x: index * (width + eq.gap)
            anchors.bottom: parent.bottom
            width: 3
            height: eq.stepping ? (eq.playing ? eq.heightAt(index, eq.now) : eq.low) : swing
            radius: 1.5
            color: eq.color
            SequentialAnimation on swing {
                running: eq.playing && !eq.stepping
                onStopped: bar.swing = eq.low
                loops: Animation.Infinite
                NumberAnimation { to: eq.peaks[bar.index]; duration: eq.rise[bar.index]; easing.type: Easing.InOutQuad }
                NumberAnimation { to: eq.low; duration: eq.fall[bar.index]; easing.type: Easing.InOutQuad }
            }
        }
    }
}
