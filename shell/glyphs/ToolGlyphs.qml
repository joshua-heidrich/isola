// Shortcuts, passwords, caffeine, capture. With `stowed` caffeine folds away:
// the quick settings are open and have it themselves.
import QtQuick
import Quickshell
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: tools
    required property var shell          // Bar.qml, takes the requests
    readonly property bool stowed: shell.quickSettingsOpen
    readonly property real gone: caffeine.natural - caffeine.width
    readonly property real restWidth: width + gone
    gap: 6; tall: Theme.barHeight
    function part(name) { return ({ capture: lens, passwords: lock })[name] ?? null; }
    function restX(tile) { return tile.x + (tile === lens ? gone : 0); }

    Sign { id: keys; width: 62; sat: 0.9; onClicked: tools.shell.shortcutsRequested()
        // A wave runs through the keys
        Mark { name: "board"; dy: 5; size: 0.86; foot: 0.3 } }
    Fold { id: lock; on: Settings.passwords; gap: 6; tall: Theme.barHeight
        Sign { id: pad; width: 52; sat: 0.9; onClicked: tools.shell.passwordsRequested()
            property real up: hovered ? 1 : 0
            Behavior on up { Spring { kind: "pop" } }
            Mark { name: "shackle"; dy: 4 - 5.5 * pad.up; size: 0.84; depth: 0.6; foot: 0.5 }
            Mark { name: "lock"; dy: 4; size: 0.84; foot: 0.3 } } }
    Fold { id: caffeine; on: !tools.stowed; gap: 6; tall: Theme.barHeight
        Sign { id: cup; width: 58
            readonly property bool awake: SystemState.caffeineOn
            rest: awake ? 0.95 : 0.6; sat: awake ? 1.1 : 0.9
            Behavior on rest { NumberAnimation { duration: 300 } }
            onClicked: {
                SystemState.caffeineOn = !SystemState.caffeineOn; // optimistic, polling corrects
                Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
            }
            property real full: awake ? 0.86 : 0
            Behavior on full { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
            property real rising: 0
            NumberAnimation on rising { running: cup.live > 0.01 && cup.awake; from: 0; to: 1; duration: 1700; loops: Animation.Infinite; onStopped: cup.rising = 0 }
            Mark { name: "mug"; dy: 5; size: 0.84; foot: 0.34; level: cup.full }
            Repeater { model: 3
                Mark { required property int index; readonly property real p: (cup.rising + index / 3) % 1
                    name: "steam"; size: 0.84; dx: -10.5 + 7.6 * index; dy: 7 - 5 * p * cup.live; foot: 0.5
                    strength: (cup.awake ? 0.85 : 0) * (1 - cup.live + cup.live * Math.sin(Math.PI * p)); Behavior on strength { enabled: cup.live < 0.01; NumberAnimation { duration: 400 } } } } } }
    Sign {
        id: lens
        readonly property bool rec: SystemState.recOn
        readonly property bool hot: rec || SystemState.recPending
        width: rec ? 74 + clock.length : 60
        Behavior on width { Spring { kind: "snappy" } }
        hue: hot ? Theme.danger : Theme.accent
        alarm: hot ? 1 : 0
        rest: rec ? 0.95 : 0.74
        sat: hot ? 1.3 : 0.9
        onClicked: {
            if (SystemState.recOn) Quickshell.execDetached([Theme.scripts + "/capture.sh", "stop"]);
            else if (!SystemState.recPending) tools.shell.captureRequested();
        }
        Item {
            x: 30 - lens.width / 2
            Mark { name: "finder"; dy: 5; size: 0.9 - 0.08 * lens.live; foot: 0.35 }
            Mark { id: eye; name: "lens"; dy: 5; size: 0.86 + 0.12 * lens.live; foot: 0.45
                property real beat: 1
                strength: lens.strength * beat
                SequentialAnimation on beat { running: lens.hot && lens.live < 0.5; loops: Animation.Infinite; onStopped: eye.beat = 1; NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } } }
        }
        Figure { id: clock; x: 64 - lens.width / 2; centered: false; text: lens.rec ? SystemState.recElapsed : ""; color: lens.ink }
    }
}
