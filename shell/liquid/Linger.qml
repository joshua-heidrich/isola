// =============================================================================
// Glass: what closes leaves, it does not vanish. Keeps a window a moment
// longer than it is wanted: LazyLoader { active: linger.live }.
// =============================================================================
import QtQuick
import "../theme"

Timer {
    property bool on: false
    readonly property bool live: on || running
    interval: Theme.milk ? 175 : 260
    onOnChanged: if (on) stop(); else if (Theme.clearType) start()
}
