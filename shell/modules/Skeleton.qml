// Placeholder bar for something that is still loading: it breathes, each
// `step` a little later than the one before, so a group reads as a wave.
// Rule: as long as an answer is not in, show these - never the text for
// "there is nothing".
import QtQuick
import "../theme"

Rectangle {
    id: bar

    property int step: 0

    implicitHeight: 16
    radius: Math.min(height / 2, 10)
    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.16)
    SequentialAnimation on opacity {
        running: bar.visible
        loops: Animation.Infinite
        PauseAnimation { duration: 110 * bar.step }
        NumberAnimation { from: 0.45; to: 1; duration: 520; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0.45; duration: 520; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 110 * Math.max(0, 5 - bar.step) }
    }
}
