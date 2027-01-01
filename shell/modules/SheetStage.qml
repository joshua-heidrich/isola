// =============================================================================
// The sheets (Activity, System, Shortcuts, speed test, wallpapers) are windows of
// their own (ModalSheet.qml). A look can show them as scenes that grow out of the
// bar instead (Look.qml, `scenes`): then this follows their `shown`.
//   SheetStage { owner: monitor; bar: bar; part: "cpu"; scene: "monitor" }
// =============================================================================
import QtQuick

IslandPanel {
    id: stage

    required property var owner         // the Scope with `shown` and `close()`
    required property var bar
    property string part: "settings"    // where it comes from

    host: bar.overlayLayer
    function follow() {
        if (!staged) return;
        if (owner.shown && !expanded) openFrom(bar.pillRect("right", part));
        else if (!owner.shown && shown) close();
    }
    onExpandedChanged: if (!expanded && owner.shown) { if (owner.close) owner.close(); else owner.shown = false; }
    readonly property bool wanted: owner.shown
    onWantedChanged: follow()
}
