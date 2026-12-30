// =============================================================================
// Glass: what closes leaves, it does not vanish. Keeps a window a moment
// longer than it is wanted: LazyLoader { active: linger.live }.
// =============================================================================
import QtQuick
import "../theme"

Timer {
    property bool on: false
    readonly property bool live: on || running || held && kept
    interval: Theme.milk ? 200 : 260
    // (milk stays under the next sheet until that one covers it)
    readonly property bool kept: Scenes.handing
    onKeptChanged: if (!kept && !on && held) start()
    property bool held: false
    onOnChanged: if (on) { stop(); held = false; } else if (Theme.clearType) { held = kept; start(); }
}
