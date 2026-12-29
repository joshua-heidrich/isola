// =============================================================================
// Tools pill: Shortcuts | Passwords | Caffeine | Capture. The capture segment
// opens the capture island; while a recording runs it shows the elapsed
// timer and a click stops it, and it pulses while a start is pending.
// State comes from SystemState. With `stowed` caffeine steps aside: the quick
// settings are open and have it as a tile.
// =============================================================================
import QtQuick
import Quickshell
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: tools

    property bool stowed: false
    // 0..1: how far caffeine is gone. It takes the divider and the spacing
    // of both with it, so nothing jumps when they leave the row
    property real stow: stowed ? 1 : 0
    Behavior on stow { Spring { kind: "snappy" } }
    readonly property real gone: Math.max(0, Math.min(1, stow))
    readonly property real restWidth: width + gone * (caffeine.implicitWidth + 11)     // with caffeine
    easeWidth: false

    signal shortcutsRequested()
    signal passwordsRequested()
    signal captureRequested()

    Seg {
        // Keyboard cheat sheet (SUPER+K)
        text: "󰌌"
        fg: Theme.textDim
        onClicked: tools.shortcutsRequested()
    }
    Sep {}
    Seg {
        // Passwords island (SUPER SHIFT -)
        visible: Settings.passwords
        text: "󰌆"
        fg: Theme.textDim
        onClicked: tools.passwordsRequested()
    }
    Sep { visible: Settings.passwords }
    Seg {
        id: caffeine
        width: implicitWidth - tools.gone * (implicitWidth + 11)
        visible: tools.gone < 0.999
        opacity: Math.max(0, 1 - 2 * tools.gone)
        clickable: !tools.stowed
        // Coffee cup = stay awake, sleep icon = idle lock active
        text: SystemState.caffeineOn ? "󰅶" : "󰒲"
        fg: SystemState.caffeineOn ? Theme.accent : Theme.textDim
        onClicked: {
            SystemState.caffeineOn = !SystemState.caffeineOn; // optimistic, polling corrects
            Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
        }
    }
    Sep { visible: caffeine.visible; opacity: caffeine.opacity }
    Seg {
        id: capSeg
        text: SystemState.recOn
            ? (hovered ? "󰓛 " + SystemState.recElapsed : "󰑊 " + SystemState.recElapsed)
            : SystemState.recPending ? "󰑊" : "󰹑"
        fg: SystemState.recOn || SystemState.recPending ? Theme.danger : Theme.textDim
        onClicked: {
            if (SystemState.recOn)
                Quickshell.execDetached([Theme.scripts + "/capture.sh", "stop"]);
            else if (!SystemState.recPending)
                tools.captureRequested();
        }
        SequentialAnimation on opacity {
            running: SystemState.recPending
            loops: Animation.Infinite
            onStopped: capSeg.opacity = 1
            NumberAnimation { to: 0.3; duration: 450; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 1; duration: 450; easing.type: Easing.InOutQuad }
        }
    }
}
