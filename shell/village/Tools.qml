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
    function part(name) { return ({ capture: lens, passwords: lock })[name] ?? null; }
    function restX(tile) { return tile.x + (tile === lens ? gone : 0); }

    KeyboardTile { sat: 0.55; onClicked: tools.shell.shortcutsRequested() }
    Fold { id: lock; on: Settings.passwords
        Chest { sat: 0.55; onClicked: tools.shell.passwordsRequested() } }
    Fold { id: caffeine; on: !tools.stowed
        Fire {
            on: SystemState.caffeineOn
            sat: on ? 1 : 0.55
            onClicked: {
                SystemState.caffeineOn = !SystemState.caffeineOn; // optimistic, polling corrects
                Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
            }
        } }
    LensTile {
        id: lens
        recording: SystemState.recOn
        pending: SystemState.recPending
        time: SystemState.recElapsed
        hue: recording || pending ? Theme.danger : (Theme.skin.tile?.hue ?? Theme.accent)
        sat: recording || pending ? 1.3 : 0.55
        onClicked: {
            if (SystemState.recOn) Quickshell.execDetached([Theme.scripts + "/capture.sh", "stop"]);
            else if (!SystemState.recPending) tools.shell.captureRequested();
        }
    }
}
