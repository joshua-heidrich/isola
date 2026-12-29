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
    gap: 2; tall: Theme.barHeight
    function part(name) { return ({ capture: iris, passwords: lock })[name] ?? null; }
    function restX(tile) { return tile.x + (tile === iris ? gone : 0); }

    Sign { id: knot; rest: 0.8; sat: 0.6; onClicked: tools.shell.shortcutsRequested()
        Rune { name: "knot"; size: 0.86; color: knot.stroke; light: knot.light; strength: knot.strength; run: knot.run; rotation: 90 * knot.live } }
    Fold { id: lock; on: Settings.passwords; gap: 2; tall: Theme.barHeight
        Sign { id: key; width: 48; rest: 0.8; sat: 0.6; onClicked: tools.shell.passwordsRequested()
            property real turned: hovered ? 1 : 0
            Behavior on turned { Spring { kind: "pop" } }
            // It turns in the lock: the bit swings round behind the stave
            Rune { name: "key"; size: 0.9; color: key.stroke; light: key.light; strength: key.strength; run: key.run
                transform: Rotation { origin.x: 0; axis { x: 0; y: 1; z: 0 } angle: 180 * key.turned } } } }
    Fold { id: caffeine; on: !tools.stowed; gap: 2; tall: Theme.barHeight
        // Awake or asleep: an eye that opens
        Sign { id: eye; width: 66
            property real open: SystemState.caffeineOn ? 1 : 0
            Behavior on open { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
            rest: SystemState.caffeineOn ? 1 : 0.8
            sat: SystemState.caffeineOn ? 1.1 : 0.6
            Behavior on rest { NumberAnimation { duration: 300 } }
            onClicked: {
                SystemState.caffeineOn = !SystemState.caffeineOn; // optimistic, polling corrects
                Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
            }
            readonly property real wide: Math.max(0, 2 * open - 1)
            readonly property real shut: Math.max(0, 1 - 2 * open)
            Rune { name: "asleep"; size: 0.88; y: 2 - 3 * eye.live * eye.shut; color: eye.stroke; light: eye.light; run: eye.run; strength: eye.strength * eye.shut }
            Item { transform: Scale { yScale: 0.15 + 0.85 * eye.wide }
                Rune { name: "lid"; size: 0.88; color: eye.stroke; strength: eye.strength * eye.wide; fade: 0.9 }
                Rune { name: "eye"; size: 0.88; x: 5 * eye.px; y: 2 * eye.py; color: eye.stroke; light: eye.light; run: eye.run; strength: eye.strength * eye.wide; fade: 0.9 }
                Rune { name: "lashes"; size: 0.88; y: -2 * eye.live; color: eye.stroke; strength: eye.strength * eye.wide; fade: 1 } } } }
    Sign {
        id: iris
        readonly property bool rec: SystemState.recOn
        width: rec ? 72 + clock.length : 62
        Behavior on width { Spring { kind: "snappy" } }
        hue: rec || SystemState.recPending ? Theme.danger : Theme.accent
        alarm: rec || SystemState.recPending ? 1 : 0
        rest: rec ? 1 : 0.8
        sat: rec || SystemState.recPending ? 1.3 : 0.6
        onClicked: {
            if (SystemState.recOn) Quickshell.execDetached([Theme.scripts + "/capture.sh", "stop"]);
            else if (!SystemState.recPending) tools.shell.captureRequested();
        }
        Item {
            x: 31 - iris.width / 2
            Rune { name: "iris"; size: 0.88; color: iris.stroke; light: iris.light; strength: iris.strength; run: iris.run; rotation: 60 * iris.live }
            // Recording: an ember in the opening. Under the pointer it is a square: stop
            Rune { id: ember; name: "gem"; color: iris.stroke; fade: 1; strength: iris.rec || SystemState.recPending ? 1 : 0; rotation: 45 * iris.live; size: 1.05 + 0.2 * iris.live
                SequentialAnimation on opacity { running: SystemState.recPending || iris.rec && iris.live < 0.5; loops: Animation.Infinite; onStopped: ember.opacity = 1; NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } } }
        }
        RuneText { id: clock; x: 66 - iris.width / 2; centered: false; size: 17; text: iris.rec ? SystemState.recElapsed : ""; color: iris.ink }
    }
}
