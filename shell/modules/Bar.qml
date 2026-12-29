// =============================================================================
// Top bar: one fullscreen layer surface that holds the bar strip AND the
// island overlays (islands are parented into overlayLayer, so a pill
// genuinely morphs into its panel).
// Strip: workspace pills | app-workspace pill ... center pill ... tools
// pill | load pill | health pill | system pill. The pills live in bar/*, polling in
// SystemState.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "./bar"

Scope {
    id: bar

    signal launcherRequested()
    signal settingsRequested(string page)     // quick settings: net | bt | "" (main page)
    signal calendarRequested()
    signal weatherRequested()
    signal mediaRequested()
    signal captureRequested()
    signal passwordsRequested()   // passwords island (tools pill)
    signal shortcutsRequested()   // keyboard cheat sheet modal
    signal activityRequested(string vital)   // system monitor modal, on this value
    signal securityRequested()    // the same, Security tab (its score)
    signal systemRequested()      // System sheet: updates + security (health pill)
    signal notificationsRequested()   // notification center (bell in the center pill)
    signal dismissRequested()     // click on the strip's empty area with an island open

    // ---- Pill registry for the Dynamic Island overlays ----
    // Trigger pills register themselves; pillRect returns their rectangle
    // in window coordinates, out of which the matching island expands.
    property var pillItems: ({})
    // Name of the pill whose island is currently expanded (the pill hides,
    // because the island box IS the pill during the morph)
    property string hiddenPill: ""
    // Bound by the shell: true while any island overlay is open. Drives the
    // window's layer, keyboard focus and input mask.
    property bool overlayOpen: false
    // Width of the open right island (quick settings / power menu), so the
    // pills left of it can slide out of its way
    property int rightIslandWidth: 0
    // The quick settings show load, updates, security and caffeine themselves:
    // the load and the health pill and the caffeine button leave meanwhile
    property bool quickSettingsOpen: false
    // Same for the islands of the tools pill (capture / passwords): only the
    // center pill is left of them
    property int captureIslandWidth: 0
    // Backends of the health pill
    property var auditor: null
    property var updater: null
    // Notification backend for the bell's count and glow
    property var notifStore: null
    // Islands are parented into this fullscreen layer by the shell, so pill
    // and panel share ONE surface and the morph is a genuine transformation.
    // Null while the window is being re-created (see winLoader).
    readonly property Item overlayLayer: winLoader.item ? winLoader.item.islandHost : null

    function registerPill(name, item) { pillItems[name] = item; }
    function pillRect(name) {
        const it = pillItems[name];
        if (!it) return Qt.rect(0, 0, 0, 0);
        const p = it.mapToItem(null, 0, 0);
        return Qt.rect(p.x, p.y, it.width, it.height);
    }

    // The pill's resting place: pillRect without the shift an open island
    // is causing right now
    function pillHome(name) {
        const r = pillRect(name);
        return winLoader.item ? winLoader.item.home(name, r) : r;
    }

    // The window is re-created whenever the set of screens changes: on
    // resume from suspend Hyprland briefly has no output (Quickshell then
    // reports a placeholder screen), and a layer surface bound to the old
    // screen never comes back on its own - the bar was simply gone.
    Loader {
        id: winLoader
        active: Quickshell.screens.length > 0
        sourceComponent: barWindow
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            winLoader.active = false;
            Qt.callLater(() => winLoader.active = Quickshell.screens.length > 0);
        }
    }

    // One fullscreen surface: bar strip on top + host layer for the islands.
    // Reserved space stays the bar height (explicit exclusive zone); the
    // transparent rest is click-through until an island opens.
    Component {
        id: barWindow

    PanelWindow {
        id: win
        screen: Quickshell.screens[0]
        property alias islandHost: islandHost

        function home(name, r) {
            const toolsX = toolsPill.x + toolsPill.width + states.width - states.natural - toolsPill.restWidth;
            if (name === "capture") return Qt.rect(pillRow.x + toolsX, r.y, toolsPill.restWidth, r.height);
            if (name === "center") return Qt.rect(strip.centerX(pillRow.x + toolsX - strip.centerGap), r.y, r.width, r.height);
            return r;
        }

        anchors { top: true; left: true; right: true }
        implicitHeight: win.screen?.height ?? 2160
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: Theme.barHeight
        WlrLayershell.namespace: "qs-bar"
        // With an island open the surface must cover everything and own the
        // keyboard; otherwise it behaves like a plain top-layer bar
        WlrLayershell.layer: bar.overlayOpen ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: bar.overlayOpen
            ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region {
            x: 0
            y: 0
            width: win.width
            height: bar.overlayOpen ? win.height : Theme.barHeight
        }

        Item {
            id: strip
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: Theme.barHeight

            // The center pill sits in the screen center unless the right side
            // needs the room: an open island pushes the pills left of it
            // outwards, and the center pill gives way just as far, in the
            // same motion (toolsPill.x already moves on the spring). It never
            // runs into the workspace pills.
            readonly property int centerGap: 16
            // How far an open capture / passwords island reaches past its pill
            property real captureReach: bar.captureIslandWidth > 0
                ? Math.max(0, bar.captureIslandWidth - toolsPill.restWidth) : 0
            Behavior on captureReach { Spring { kind: "snappy" } }
            readonly property real rightLimit: pillRow.x + toolsPill.x - captureReach - centerGap
            function centerX(limit) {
                return Math.round(Math.max(pillRow.x + wsPills.width + centerGap,
                    Math.min((width - centerPill.width) / 2, limit - centerPill.width)));
            }

            // Empty strip area: with an island open a click here dismisses it
            // (the pills above still get their clicks first). The island's
            // own scrim only covers the screen below the strip.
            MouseArea {
                anchors.fill: parent
                enabled: bar.overlayOpen
                onClicked: bar.dismissRequested()
            }

            RowLayout {
                id: pillRow
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                WorkspacePills { id: wsPills }

                // Spacer pushing the right side to the right
                Item { Layout.fillWidth: true }

                ToolsPill {
                    id: toolsPill
                    stowed: bar.quickSettingsOpen
                    Component.onCompleted: bar.registerPill("capture", toolsPill)
                    opacity: bar.hiddenPill === "capture" ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    onShortcutsRequested: bar.shortcutsRequested()
                    onPasswordsRequested: bar.passwordsRequested()
                    onCaptureRequested: bar.captureRequested()
                }

                // Load and health. They slide left (and the pills before them)
                // while the power menu is open, since the island is wider than
                // its trigger pill. The quick settings take their place: they
                // fade under the island and the tools pill moves up to it
                Item {
                    id: states
                    readonly property real natural: loadPill.width + pillRow.spacing + healthPill.width
                    readonly property bool stowed: bar.quickSettingsOpen
                    property real slide: bar.rightIslandWidth > 0 && !stowed
                        ? Math.max(0, bar.rightIslandWidth - sysPill.width + 8) : 0
                    Behavior on slide { Spring { kind: "snappy" } }
                    property real stow: stowed ? 1 : 0
                    Behavior on stow { Spring { kind: "snappy" } }
                    property real room: 0        // what the island needs, kept while it closes
                    Binding on room {
                        when: states.stowed
                        value: Math.max(0, bar.rightIslandWidth - sysPill.width)
                        restoreMode: Binding.RestoreNone
                    }
                    implicitWidth: (natural + slide) * (1 - stow) + room * stow
                    implicitHeight: healthPill.height

                    HealthPill {
                        id: healthPill
                        present: !states.stowed
                        enabled: present
                        anchors { right: parent.right; rightMargin: states.slide; verticalCenter: parent.verticalCenter }
                        auditor: bar.auditor
                        updater: bar.updater
                        onClicked: bar.systemRequested()
                        onSecurityClicked: bar.securityRequested()
                    }
                    LoadPill {
                        id: loadPill
                        present: !states.stowed
                        enabled: present
                        anchors { right: healthPill.left; rightMargin: pillRow.spacing; verticalCenter: parent.verticalCenter }
                        onClicked: vital => bar.activityRequested(vital)
                    }
                }

                SystemPill {
                    id: sysPill
                    Component.onCompleted: bar.registerPill("right", sysPill)
                    opacity: bar.hiddenPill === "right" ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    onClicked: page => bar.settingsRequested(page)
                }
            }

            // The WHOLE center pill morphs into the calendar/weather/media/
            // notification/launcher islands and hides while one of them is open
            CenterPill {
                id: centerPill
                notifStore: bar.notifStore
                x: strip.centerX(strip.rightLimit)
                anchors.verticalCenter: parent.verticalCenter
                Component.onCompleted: bar.registerPill("center", centerPill)
                opacity: bar.hiddenPill === "center" ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                onLauncherRequested: bar.launcherRequested()
                onCalendarRequested: bar.calendarRequested()
                onWeatherRequested: bar.weatherRequested()
                onMediaRequested: bar.mediaRequested()
                onNotificationsRequested: bar.notificationsRequested()
            }
        }

        // Island overlays render here, above the strip but in the same window
        Item {
            id: islandHost
            anchors.fill: parent
        }
    }
    }
}
