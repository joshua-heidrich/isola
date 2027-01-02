// =============================================================================
// Top bar: one fullscreen layer surface that holds the bar strip AND the
// island overlays (islands are parented into overlayLayer, so a pill
// genuinely morphs into its panel).
// Strip: workspace pills | app-workspace pill ... center pill ... tools
// pill | load pill | health pill | system pill. The pills live in bar/*, polling in
// SystemState. A look (services/Looks.qml: tiles, glyphs …, or one of the user's)
// puts a group of its own in the place of every pill: each place in the strip
// is a Slot that holds the one or the other, both with the same names, so the
// layout and the islands don't care.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "../liquid"
import "./bar"

Scope {
    id: bar

    signal launcherRequested()
    signal soundRequested()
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
    property string openPill: ""        // the same, but only until its island begins to close
    // For a bar without pills: only what was clicked is gone, until it has closed
    property var hiddenParts: []
    // Bound by the shell: true while any island overlay is open. Drives the
    // window's layer, keyboard focus and input mask.
    property bool overlayOpen: false
    // A fullscreen sheet is open: glass has nothing that would cover the bar
    property bool sheetOpen: false
    // Milk: a sheet is a pane as large as the screen. Once it is there, the glass
    // below it is not worked out any more
    property bool coveredBySheet: false
    property bool covered: false
    onCoveredBySheetChanged: { covered = false; settle.restart(); }
    Timer { id: settle; interval: 2 * Theme.animSheet; onTriggered: bar.covered = bar.coveredBySheet }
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
    property var sound: null
    // Islands are parented into this fullscreen layer by the shell, so pill
    // and panel share ONE surface and the morph is a genuine transformation.
    // Null while the window is being re-created (see winLoader).
    readonly property Item overlayLayer: winLoader.item ? winLoader.item.islandHost : null

    function registerPill(name, item) { pillItems[name] = item; }
    // `part`: the tile the island belongs to, when the bar is made of tiles
    function pillRect(name, part) {
        const it = pillItems[name];
        const at = it?.part && (part !== undefined || Looks.current?.bar) ? it.part(part ?? name) ?? it : it;
        if (!at) return Qt.rect(0, 0, 0, 0);
        // Signs as high as the bar: an island starts lower
        const inset = Looks.current?.inset ?? 0;
        return at.mapToItem(null, 0, inset, at.width, at.height - 2 * inset);
    }

    // The middle of the little cover in the media pill
    function coverAt() {
        const it = pillItems.center?.cover;
        return it ? it.mapToItem(null, it.width / 2, 0).x : 0;
    }

    // The pill's resting place: pillRect without the shift an open island
    // is causing right now
    function pillHome(name, part) {
        const r = pillRect(name, part);
        return winLoader.item && !Looks.current?.bar ? winLoader.item.home(name, r, part) : r;
    }

    // One look gives way to the next while the strip is out of sight
    readonly property bool narrow: (Quickshell.screens[0]?.width ?? 3000) < 2300
    Component.onCompleted: { Looks.bar = bar; Looks.use(Theme.barStyle); }
    property real veil: 0
    Connections { target: Theme; function onBarStyleChanged() { swap.restart(); } }
    // The user's own looks are found a moment after the start
    Connections { target: Looks; function onOwnChanged() { if (Looks.name !== Theme.barStyle) swap.restart(); } }
    SequentialAnimation {
        id: swap
        NumberAnimation { target: bar; property: "veil"; to: 1; duration: 180; easing.type: Easing.InCubic }
        ScriptAction { script: Looks.use(Theme.barStyle) }
        PauseAnimation { duration: 60 }
        NumberAnimation { target: bar; property: "veil"; to: 0; duration: 420; easing.type: Easing.OutCubic }
    }

    // What a look draws between the wallpaper and the bar
    LazyLoader {
        id: ground
        active: !!Looks.current?.ground && Quickshell.screens.length > 0
        component: Looks.current?.ground ?? null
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

        component Part: Region {
            property Item at
            readonly property bool on: Theme.milk && !bar.covered && at.opacity > 0 && strip.opacity > 0
            // (with room for what a press or the way in adds)
            x: on ? Math.floor((at.parent === pillRow ? pillRow.x : 0) + at.x) - 4 : 0
            y: on ? Math.floor((Theme.barHeight - at.height) / 2) - 4 : 0
            width: on ? Math.ceil(at.width) + 9 : 0
            height: on ? Math.ceil(at.height) + 8 : 0
        }

        // A place in the strip: a pill, or what the look has in its stead
        component Slot: Loader {
            id: slot
            property string name
            property Component pill
            property string part            // its name in a Look.qml
            readonly property real restWidth: item?.restWidth ?? width
            active: !Looks.current?.bar
            sourceComponent: Looks.current?.[part] ?? pill
            onLoaded: if (name !== "") bar.registerPill(name, item)
            // Hidden while its island is open: that IS the pill then
            readonly property bool away: name !== "" && bar.hiddenPill === name
            // So it is where an island from the middle stands (it would shine through; those from the
            // right push their neighbors aside), or where a neighbor is pushed into it
            property bool crowded: false
            readonly property real from: strip.fit * (x + (parent === stats ? pillRow.x + stats.x : parent === pillRow ? pillRow.x : 0))
            readonly property bool under: crowded || bar.openPill === "center" && islandHost.children.some(c => c.over?.width > 0
                && from < c.over.x + c.over.width + 4 && from + strip.fit * width > c.over.x - 4)
            opacity: Theme.milk ? (there > 0 ? 1 : 0) : away || under ? 0 : 1
            enabled: !((away || under) && (Looks.drawn || Theme.milk))
            // Milk: two panes on top of each other are not one, so the box takes over the ground at
            // once and gives it back at the pace it goes itself. What stands on it fades while the
            // content of the island is already coming, and is back before the box has landed
            property real ground: 1
            onAwayChanged: turnGround()
            onUnderChanged: turnGround()
            function turnGround() {
                back.stop(); leave.stop();
                if (away) ground = 0; else if (under) leave.start(); else back.start();
            }
            NumberAnimation { id: leave; target: slot; property: "ground"; to: 0; duration: 80; easing.type: Easing.OutQuad }
            NumberAnimation { id: back; target: slot; property: "ground"; to: 1; duration: Theme.animFast; easing.type: Easing.OutCubic }
            Binding { target: slot.item; property: "pane"; value: slot.ground; when: Theme.milk && slot.item?.pane !== undefined }
            readonly property bool emptied: Theme.milk && (under || name !== "" && bar.openPill === name)
            property real there: emptied ? 0 : 1
            Behavior on there {
                id: turn        // (targetValue: `emptied` may not have reached the durations yet)
                SequentialAnimation {
                    PauseAnimation { duration: turn.targetValue > 0 ? 40 : 0 }
                    NumberAnimation { duration: turn.targetValue > 0 ? 110 : 55; easing.type: Easing.OutQuad }
                }
            }
            layer.enabled: Theme.milk && there > 0 && there < 1
            layer.effect: CodeFade { strength: slot.there; least: 0.5 }
            Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        }

        function home(name, r, part) {
            const it = bar.pillItems[name], f = strip.fit;
            const tile = part !== undefined && it?.part ? it.part(part) : null;
            const toolsX = toolsPill.x + toolsPill.width + stats.width - stats.natural - toolsPill.restWidth;
            if (name === "capture") return Qt.rect(f * (pillRow.x + toolsX + (tile ? it.restX(tile) : 0)), r.y, tile ? r.width : f * toolsPill.restWidth, r.height);
            if (name === "center") return Qt.rect(f * (strip.centerX(pillRow.x + toolsX - strip.centerGap) + (tile ? tile.x : 0)), r.y, r.width, r.height);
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

        // Where this window has any pixels: the strip and the open islands.
        // Qt reports the whole surface as changed on every frame, so without
        // this each tick of the equalizer redraws the entire screen; the glass
        // plugin cuts that down to this region (drawn_region in surfaces.lua).
        // Whatever is drawn outside of it does not show up.
        BackgroundEffect.blurRegion: Theme.translucent ? drawnRegion : null
        Region {
            id: drawnRegion
            width: Theme.milk ? 0 : win.width
            height: Theme.milk ? 0 : Theme.barHeight
            // Milk: pill by pill, so that the glass knows what has a window behind it
            Region { width: mark.visible ? 8 + 4 * controls.count : 0; height: mark.visible ? 8 : 0 }
            Part { at: wsPills }
            Part { at: centerPill }
            Part { at: toolsPill }
            Part { at: stats }
            Part { at: sysPill }
            Region {
                readonly property rect r: own.item?.whole ? Qt.rect(0, 0, win.width, win.height) : islandHost.reach
                x: Math.floor(r.x); y: Math.floor(r.y)
                width: Math.ceil(r.width) + 1; height: Math.ceil(r.height) + 1
            }
        }

        // A look can bring a bar of its own, without any pills
        Loader {
            id: own
            width: win.width
            height: Theme.barHeight
            sourceComponent: Looks.current?.bar ?? null
        }

        Item {
            id: strip
            visible: !Looks.current?.bar
            // Tiles need more room than pills: on a screen too narrow for
            // them the song gives way first, then the strip gets smaller
            readonly property real wanted: wsPills.width + centerPill.width + toolsPill.restWidth + stats.natural + sysPill.width
                + 32 + 2 * centerGap + 2 * pillRow.spacing
            property real fit: Looks.drawn ? Math.max(0.6, Math.min(1, win.width / wanted)) : 1
            Behavior on fit { Spring { kind: "smooth" } }
            width: win.width / fit
            height: Theme.barHeight / fit
            scale: fit
            transformOrigin: Item.TopLeft
            opacity: 1 - bar.veil
            transform: Translate { y: -14 * bar.veil }

            // The center pill sits in the screen center unless the right side
            // needs the room: an open island pushes the pills left of it
            // outwards, and the center pill gives way just as far, in the
            // same motion (toolsPill.x already moves on the spring). It never
            // runs into the workspace pills.
            readonly property int centerGap: 16
            // How far an open capture / passwords island reaches past its pill
            property real captureReach: bar.captureIslandWidth > 0
                ? Math.max(0, bar.captureIslandWidth / fit - toolsPill.restWidth) : 0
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
                enabled: bar.overlayOpen && !Theme.milk
                onClicked: bar.dismissRequested()
            }

            RowLayout {
                id: pillRow
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: Looks.current?.spacing ?? 8

                Slot { id: wsPills; part: "spaces"; pill: Component { WorkspacePills {} } }

                // Spacer pushing the right side to the right
                Item { Layout.fillWidth: true }

                Slot {
                    id: toolsPill
                    part: "tools"
                    name: "capture"
                    pill: Component {
                        ToolsPill {
                            stowed: bar.quickSettingsOpen
                            onShortcutsRequested: bar.shortcutsRequested()
                            onPasswordsRequested: bar.passwordsRequested()
                            onCaptureRequested: bar.captureRequested()
                        }
                    }
                }

                // Load and health. They slide left (and the pills before them)
                // while the power menu is open, since the island is wider than
                // its trigger pill. The quick settings take their place: they
                // fade under the island and the tools pill moves up to it
                Item {
                    id: stats
                    readonly property real natural: loadPill.width + pillRow.spacing + healthPill.width
                    readonly property bool stowed: bar.quickSettingsOpen
                    property real slide: bar.rightIslandWidth > 0 && !stowed
                        ? Math.max(0, bar.rightIslandWidth / strip.fit - sysPill.width + 8) : 0
                    Behavior on slide { Spring { kind: "snappy" } }
                    property real stow: stowed ? 1 : 0
                    Behavior on stow { Spring { kind: "snappy" } }
                    property real room: 0        // what the island needs, kept while it closes
                    Binding on room {
                        when: stats.stowed
                        value: Math.max(0, bar.rightIslandWidth / strip.fit - sysPill.width)
                        restoreMode: Binding.RestoreNone
                    }
                    implicitWidth: (natural + slide) * (1 - stow) + room * stow
                    implicitHeight: healthPill.height

                    Slot {
                        id: healthPill
                        part: "health"
                        name: "health"
                        anchors { right: parent.right; rightMargin: stats.slide; verticalCenter: parent.verticalCenter }
                        pill: Component {
                            HealthPill {
                                present: !stats.stowed
                                enabled: present
                                auditor: bar.auditor
                                updater: bar.updater
                                onClicked: bar.systemRequested()
                                onSecurityClicked: bar.securityRequested()
                            }
                        }
                    }
                    Slot {
                        id: loadPill
                        part: "load"
                        name: "load"
                        anchors { right: healthPill.left; rightMargin: pillRow.spacing; verticalCenter: parent.verticalCenter }
                        pill: Component {
                            LoadPill {
                                present: !stats.stowed
                                enabled: present
                                onClicked: vital => bar.activityRequested(vital)
                            }
                        }
                    }
                }

                Slot {
                    id: sysPill
                    part: "system"
                    name: "right"
                    pill: Component {
                        SystemPill {
                            devices: bar.sound
                            onSoundRequested: bar.soundRequested()
                            onClicked: page => bar.settingsRequested(page)
                        }
                    }
                }
            }

            // The WHOLE center pill morphs into the calendar/weather/media/
            // notification/launcher islands and hides while one of them is open
            Slot {
                id: centerPill
                part: "center"
                name: "center"
                x: strip.centerX(strip.rightLimit)
                crowded: strip.captureReach + stats.slide + stats.stow > 1 && x + width > strip.rightLimit + strip.centerGap - 4
                anchors.verticalCenter: parent.verticalCenter
                pill: Component {
                    CenterPill {
                        notifStore: bar.notifStore
                        onLauncherRequested: bar.launcherRequested()
                        onCalendarRequested: bar.calendarRequested()
                        onWeatherRequested: bar.weatherRequested()
                        onMediaRequested: bar.mediaRequested()
                        onNotificationsRequested: bar.notificationsRequested()
                    }
                }
            }
        }

        // Island overlays render here, above the strip but in the same window. (Milk: below it, there
        // the pill's content fades over the box that takes its place)
        MouseArea {
            z: -2
            width: win.width; height: Theme.barHeight
            enabled: Theme.milk && bar.overlayOpen
            onClicked: bar.dismissRequested()
        }
        // How far the pictures of the open island are, for the material (liquid/Arrival.qml)
        Rectangle {
            id: mark
            readonly property var open: islandHost.children.filter(c => c.visible && c.pictures !== undefined)
            readonly property real way: (open.find(c => c.focused) ?? open[0])?.pictures ?? 1
            width: 8; height: 8
            antialiasing: false
            visible: Theme.milk && (way < 1 || focusRegion.box.width > 0 || controls.count > 0)
            GlassRegion {
                id: focusRegion
                box: {
                    const r = wsPills.item?.selection;
                    if (!r || r.width <= 0 || !Theme.milk || bar.covered) return Qt.rect(0, 0, 0, 0);
                    return Qt.rect(pillRow.x + wsPills.x + r.x, wsPills.y + r.y - 14 * bar.veil, r.width, r.height);
                }
            }
            GlassMap {
                id: controls
                island: true
                roots: [strip, islandHost]
                visible: count > 0
            }
            // (green: where the pill's own cover stands, which is not the island's)
            property real cover: 0
            onWayChanged: if (way < 1) cover = bar.coverAt() / win.width
            color: Qt.rgba(1, cover, way, 1)
        }
        Item {
            id: islandHost
            z: Theme.milk ? -1 : 0
            anchors.fill: parent
            // All islands that are shown; two overlap while one replaces the other
            readonly property rect reach: {
                const open = children.map(c => c.reach).filter(r => r && r.width > 0);
                if (open.length === 0) return Qt.rect(0, 0, 0, 0);
                const x = Math.min(...open.map(r => r.x)), y = Math.min(...open.map(r => r.y));
                return Qt.rect(x, y, Math.max(...open.map(r => r.x + r.width)) - x, Math.max(...open.map(r => r.y + r.height)) - y);
            }
        }
    }
    }
}
