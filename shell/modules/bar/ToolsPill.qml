// =============================================================================
// Tools pill: Shortcuts | Activity | Passwords | Caffeine | Capture. The capture segment
// opens the capture island; while a recording runs it shows the elapsed
// timer and a click stops it, and it pulses while a start is pending.
// State comes from SystemState.
// =============================================================================
import QtQuick
import Quickshell
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: tools

    signal shortcutsRequested()
    signal activityRequested()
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
        // Activity monitor (CTRL SHIFT ESC)
        text: "󰄪"
        fg: Theme.textDim
        onClicked: tools.activityRequested()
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
        // Coffee cup = stay awake, sleep icon = idle lock active
        text: SystemState.caffeineOn ? "󰅶" : "󰒲"
        fg: SystemState.caffeineOn ? Theme.accent : Theme.textDim
        onClicked: {
            SystemState.caffeineOn = !SystemState.caffeineOn; // optimistic, polling corrects
            Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
        }
    }
    Sep {}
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
