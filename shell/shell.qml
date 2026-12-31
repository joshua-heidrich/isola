//@ pragma IconTheme Papirus-Dark
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
// =============================================================================
// Shell entry point (runs as the quickshell.service user unit, see modules/home.nix)
// The pragma above picks the icon theme for Quickshell.iconPath (launcher).
//
// Architecture: one bar window (Bar) whose pills morph into Dynamic Island
// panels (IslandPanel instances parented into the bar window): launcher /
// clipboard (Launcher), quick settings (QuickSettings), power menu
// (PowerMenu), notification center (NotificationCenter, from the
// center pill's bell), calendar, weather, media, capture and passwords islands. The volume OSD
// is inline in the center pill. Fullscreen modals on their own overlay
// windows: wallpaper picker, power confirm, speed test, shortcuts sheet, the
// Activity monitor and the System sheet (updates + security).
// Maintenance runs the update on its own once a week. Shared state (load, toggles, recording, weather,
// media player, AI provider, a running software update) lives in the SystemState singleton; colors, type
// scale and animation tokens in Theme.
//
// Modal rule: only one overlay is open at a time (closeOverlays/modalToggle).
// Islands close when the compositor moves focus elsewhere.
//
// IPC targets (qs ipc call <target> <function>):
//   launcher       toggle | clipboard | grid | search <q> | launch <id>
//   wallpaper      toggle
//   power          toggle
//   quicksettings  toggle | page <net|bt|sound|look> | confirm
//   calendar       toggle
//   weather        toggle
//   media          toggle
//   capture        toggle
//   passwords      toggle | search <q>
//   speedtest      toggle
//   shortcuts      toggle
//   activity       toggle
//   audit          toggle | run | start   (System sheet, Security tab)
//   update         toggle | start         (System sheet)
//   auth           cancel   (an open password prompt)
//   notifications  toggle | dnd | closeLatest | closeAll   (toggle: the center)
//   ai             toggle | ask <prompt>
//   stage          opened | closed | switched | noticed | passed | finished   (debug)
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "./theme"
import "./scenes"
import "./services"
import "./liquid"
import "./modules"
import "./modules/auth"

ShellRoot {
    id: root

    Component.onCompleted: Quickshell.watchFiles = true

    // AI pill/IPC open the active provider's terminal panel on workspace 11
    readonly property string aiPanel: Theme.scripts + "/ai-panel.sh"

    // ---- Modal behavior: only one overlay is open at a time.
    // Island panels expand out of their trigger pill (bar.pillRect). ----
    // Milk: the milk of a sheet runs out from what called it: on another sheet that is where the pointer is
    function callFrom(p) {
        const over = bar.modalOpen || powerConfirm.action !== "";
        const r = over ? null : p === monitor ? bar.pillRect("load") : p === softwareUpdate ? bar.pillRect("health") : p === wallpaperPicker ? null : bar.pillRect("right");
        const s = Quickshell.screens[0];
        Scenes.handing = over && (p === powerConfirm || !p.shown) && (p === quickSettings ? p.sheet : [monitor, softwareUpdate, wallpaperPicker, speedTest, shortcuts, powerConfirm].includes(p));
        Scenes.from = over ? Scenes.pointer : r?.width > 0 && s ? Qt.point((r.x + r.width / 2) / s.width, (r.y + r.height / 2) / s.height) : Qt.point(0.5, 0.5);
    }
    function confirm(action) { trail = []; callFrom(powerConfirm); powerConfirm.open(action); }

    // Milk: the sheets that led here. Esc or a click beside the one that is open goes back to the last of them,
    // as it was; the same after a key or from the bar goes back to the desk
    property var trail: []
    function lead(ask) {
        // (`shown` holds on until it has run out)
        const here = quickSettings.expanded && quickSettings.sheet ? { sheet: quickSettings, page: quickSettings.page }
            : softwareUpdate.shown ? { sheet: softwareUpdate } : null, before = trail;
        ask();
        // (what is still there below needs no way back)
        trail = Theme.milk && here && !(here.sheet.expanded ?? here.sheet.shown) ? [...before, here] : before;
    }
    function goBack(p) {
        const rest = trail.slice(0, -1), last = trail[trail.length - 1];
        if (last?.sheet === quickSettings) {
            quickSettings.startPage = last.page;
            modalToggle(quickSettings, "right", last.page);
            quickSettings.startPage = "";
        } else if (last) {
            closeOverlays(last.sheet);
            last.sheet.open(last.sheet.tab);
        }
        p.close();
        trail = rest;
    }
    // Milk: an island that is open hands its body to the next one instead of closing (IslandPanel.qml)
    function closeOverlays(except) {
        trail = [];
        if (except && Theme.milk) callFrom(except);
        if (except !== launcher) launcher.close();
        if (except !== quickSettings) quickSettings.close();
        if (except !== notifCenter) notifCenter.close();
        if (except !== wallpaperPicker) wallpaperPicker.shown = false;
        if (except !== powerMenu) powerMenu.close();
        if (except !== calendarPanel) calendarPanel.close();
        if (except !== weatherPanel) weatherPanel.close();
        if (except !== mediaPanel) mediaPanel.close();
        if (except !== capturePanel) capturePanel.close();
        if (except !== passwordsPanel) passwordsPanel.close();
        if (except !== speedTest && speedTest.shown) speedTest.close();
        if (except !== shortcuts && shortcuts.shown) shortcuts.close();
        if (except !== monitor && monitor.shown) monitor.close();
        if (except !== softwareUpdate && softwareUpdate.shown) softwareUpdate.close();
    }
    // `pill` names the trigger pill of an island, `part` its tile when the
    // bar is made of tiles or glyphs; sheets have none
    function modalToggle(p, pill, part) {
        closeOverlays(p);
        if (pill === undefined) p.toggle();
        else p.toggle(aim(p, pill, part));
    }
    function aim(p, pill, part) {
        p.homeRect = bar.pillHome(pill, part);
        p.anchorRect = Looks.drawn ? bar.pillHome(pill) : Qt.rect(0, 0, 0, 0);
        return bar.pillRect(pill, part);
    }
    function launcherToggle() {
        closeOverlays(launcher);
        launcher.toggleApps(aim(launcher, "center", "launcher"));
    }

    // True while any island is open (incl. the collapse animation)
    readonly property bool islandOpen:
        launcher.shown || powerMenu.shown || calendarPanel.shown
        || weatherPanel.shown || mediaPanel.shown
        || (quickSettings.shown && !quickSettings.sheet) || capturePanel.shown || passwordsPanel.shown
        || notifCenter.shown || stages.some(x => x.shown)
    readonly property var stages: [monitorStage, systemStage, shortcutStage, speedStage, wallpaperStage]

    // A live wallpaper rests while a sheet covers it (wallpaper.qml)
    FileView {
        id: sheetState
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-sheet.state"
        printErrors: false
        Component.onCompleted: setText("open\n")
    }
    Bar {
        id: bar
        overlayOpen: root.islandOpen
        readonly property bool modalOpen: monitor.shown || shortcuts.shown || speedTest.shown || softwareUpdate.shown || wallpaperPicker.shown
            || (quickSettings.shown && quickSettings.sheet)
        // (with a second screen the sheet may stand on that one)
        coveredBySheet: Theme.milk && modalOpen && Quickshell.screens.length === 1
        onCoveredChanged: sheetState.setText(covered ? "covered\n" : "open\n")
        sheetOpen: !Theme.liquid && modalOpen
            || powerConfirm.action !== "" || (authPrompt.active && !authPrompt.inSheet)
        notifStore: notifStore
        auditor: securityAudit
        updater: softwareUpdate
        onSystemRequested: root.modalToggle(softwareUpdate)
        onSecurityRequested: { root.closeOverlays(softwareUpdate); softwareUpdate.toggleTab("security"); }
        onLauncherRequested: root.launcherToggle()
        onSettingsRequested: page => {
            quickSettings.startPage = page;
            root.modalToggle(quickSettings, "right", page);
            quickSettings.startPage = "";
        }
        onCalendarRequested: root.modalToggle(calendarPanel, "center", "calendar")
        onWeatherRequested: root.modalToggle(weatherPanel, "center", "weather")
        onMediaRequested: root.modalToggle(mediaPanel, "center", "media")
        onCaptureRequested: root.modalToggle(capturePanel, "capture", "capture")
        onPasswordsRequested: root.modalToggle(passwordsPanel, "capture", "passwords")
        onShortcutsRequested: root.modalToggle(shortcuts)
        onActivityRequested: vital => { root.closeOverlays(monitor); if (!monitor.shown) monitor.toggle(); monitor.selectVital(vital); }
        onNotificationsRequested: root.modalToggle(notifCenter, "center", "notifications")
        onDismissRequested: root.closeOverlays(null)

        // The trigger pill hides while its island is EXPANDED. During the
        // collapse it is restored underneath the still-opaque box, so the
        // box's final crossfade lands on a fully visible pill (no flicker).
        // Milk is not opaque: there it stays away until that crossfade (covers).
        hiddenPill: launcher.covers ? "center"
            : (calendarPanel.covers || weatherPanel.covers) ? "center"
            : mediaPanel.covers ? "center"
            : (capturePanel.covers || passwordsPanel.covers) ? "capture"
            : (powerMenu.covers || quickSettings.covers) ? "right"
            : notifCenter.covers ? "center"
            : ""
        openPill: [[launcher, "center"], [calendarPanel, "center"], [weatherPanel, "center"], [mediaPanel, "center"], [notifCenter, "center"],
            [capturePanel, "capture"], [passwordsPanel, "capture"], [powerMenu, "right"], [quickSettings, "right"]].find(x => x[0].expanded && !x[0].sheet)?.[1] ?? ""
        hiddenParts: [[calendarPanel, "calendar"], [weatherPanel, "weather"], [mediaPanel, "media"], [notifCenter, "notifications"], [launcher, "launcher"],
            [capturePanel, "capture"], [passwordsPanel, "passwords"], [powerMenu, "settings"],
            [quickSettings, ["net", "bt"].includes(quickSettings.startPage) ? quickSettings.startPage : "settings"], ...root.stages.map(x => [x, x.part])]
            .filter(x => x[0].shown).map(x => x[1])
        // The pills left of an open right island slide out of its way
        rightIslandWidth: quickSettings.expanded && !quickSettings.sheet ? quickSettings.panelWidth
            : powerMenu.expanded ? powerMenu.panelWidth : 0
        quickSettingsOpen: quickSettings.expanded
        captureIslandWidth: capturePanel.expanded ? capturePanel.panelWidth
            : passwordsPanel.expanded ? passwordsPanel.panelWidth : 0
    }

    Launcher {
        id: launcher
        host: bar.overlayLayer
        onAskAi: prompt => Quickshell.execDetached(
            prompt !== "" ? [root.aiPanel, prompt] : [root.aiPanel, "--new"])
        onResumeAi: (sessionId, prompt) => Quickshell.execDetached(
            prompt !== "" ? [root.aiPanel, "--resume", sessionId, prompt]
                          : [root.aiPanel, "--resume", sessionId])
    }

    WallpaperPicker { id: wallpaperPicker }
    PowerConfirm { id: powerConfirm; onDismissed: root.goBack(powerConfirm); restartNote: softwareUpdate.gainLine }
    PowerMenu {
        id: powerMenu
        host: bar.overlayLayer
        onConfirmRequested: action => root.confirm(action)
    }
    QuickSettings {
        id: quickSettings
        host: bar.overlayLayer
        auditBackend: securityAudit
        updateBackend: softwareUpdate
        notifStore: notifStore
        onActivityRequested: vital => root.lead(() => bar.activityRequested(vital))
        onSpeedtestRequested: root.lead(() => root.modalToggle(speedTest))
        onSystemRequested: root.lead(() => root.modalToggle(softwareUpdate))
        onSecurityRequested: root.lead(() => bar.securityRequested())
        onConfirmRequested: action => root.lead(() => { root.confirm(action); quickSettings.close(); })
    }
    CapturePanel { id: capturePanel; host: bar.overlayLayer }
    PasswordsPanel { id: passwordsPanel; host: bar.overlayLayer }
    CalendarPanel { id: calendarPanel; host: bar.overlayLayer }
    WeatherPanel { id: weatherPanel; host: bar.overlayLayer }
    MediaPanel { id: mediaPanel; host: bar.overlayLayer }
    NotificationStore { id: notifStore }   // data backend: center pill's bell + center
    NotificationCenter { id: notifCenter; host: bar.overlayLayer; store: notifStore }
    SpeedTest { id: speedTest; onDismissed: root.goBack(speedTest) }
    Shortcuts { id: shortcuts; onDismissed: root.goBack(shortcuts) }    // keyboard cheat sheet (SUPER+K)
    Monitor { id: monitor; onDismissed: root.goBack(monitor) }        // system monitor (CTRL SHIFT ESC)
    // In glass those sheets are scenes that grow out of the bar as well
    SheetStage { id: monitorStage; owner: monitor; bar: bar; part: monitor.vital; scene: Component { MonitorScene { panel: monitorStage } } }
    SheetStage { id: systemStage; owner: softwareUpdate; bar: bar; part: softwareUpdate.tab === "security" ? "security" : "system"; scene: Component { SystemScene { panel: systemStage } } }
    SheetStage { id: shortcutStage; owner: shortcuts; bar: bar; part: "shortcuts"; scene: Component { ShortcutScene { panel: shortcutStage } } }
    SheetStage { id: speedStage; owner: speedTest; bar: bar; part: "net"; scene: Component { SpeedScene { panel: speedStage } } }
    SheetStage { id: wallpaperStage; owner: wallpaperPicker; bar: bar; scene: Component { WallpaperScene { panel: wallpaperStage } } }
    SecurityAudit { id: securityAudit }   // audits and how vulnerabilities get fixed
    SoftwareUpdate {               // System sheet: updates + security (health pill, quick settings)
        id: softwareUpdate
        auditor: securityAudit
        auth: authPrompt
        onDismissed: root.goBack(softwareUpdate)
        onRestartRequested: root.lead(() => root.confirm("reboot"))
        // Another agent's password dialog is a normal window: any overlay would cover it
        onPasswordPending: root.closeOverlays(null)
        onReturnRequested: { root.closeOverlays(softwareUpdate); softwareUpdate.open(); }
    }
    AuthPrompt {                   // polkit agent: password prompts of the whole session
        id: authPrompt
        updater: softwareUpdate
        onPromptOpened: root.closeOverlays(null)
    }
    Maintenance { updater: softwareUpdate; auditor: securityAudit }   // weekly update, audits
    Stage { id: stage; bar: bar; updater: softwareUpdate; notifStore: notifStore }   // what a look acts out on the desk
    ScreenCorners {}               // rounded screen corners (quick settings, DISPLAY chip)

    // Close open islands when the compositor moves attention elsewhere
    // (workspace switch or another window taking focus). A focus grab does
    // not work here: the islands share the bar surface, which never takes
    // toplevel focus, so the grab clears itself immediately.
    // Tracked by window address (activewindowv2): the plain activewindow
    // event also fires when the focused window merely changes its title -
    // a music player does that after play/pause/skip, which closed the media
    // island right after every click on its controls.
    property string activeAddress: ""
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "workspace") {
                if (root.islandOpen) root.closeOverlays(null);
            } else if (event.name === "activewindowv2") {
                // Empty = focus on nothing (e.g. the island's own overlay
                // layer right after opening) - not a move to another window
                const addr = event.data;
                if (addr === "" || addr === root.activeAddress) return;
                root.activeAddress = addr;
                if (root.islandOpen) root.closeOverlays(null);
            }
        }
    }

    // ---- IPC for the Hyprland keybinds ----
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.launcherToggle(); }
        function grid(): void { launcher.nextView(); }                     // debug: cycle the view
        function search(q: string): void { launcher.setQuery(q); }          // debug
        // debug: launch a desktop entry the way the launcher does
        function launch(id: string): void {
            const e = DesktopEntries.byId(id);
            if (e) launcher.activate(e); else console.log("launcher: no entry " + id);
        }
        function clipboard(): void {
            root.closeOverlays(launcher);
            launcher.openClipboard(root.aim(launcher, "center", "launcher"));
        }
    }
    IpcHandler {
        target: "stage"          // debug: opened x y w h | closed x y w h | switched | noticed | passed | finished
        function opened(x: int, y: int, w: int, h: int): void { stage.scene?.opened(Qt.rect(x, y, w, h), ""); }
        function closed(x: int, y: int, w: int, h: int): void { stage.scene?.closed(Qt.rect(x, y, w, h)); }
        function switched(way: int): void { stage.scene?.switched(way); }
        function noticed(): void { stage.scene?.noticed(); }
        function passed(): void { stage.scene?.passed(); }
        function finished(): void { stage.scene?.finished(); }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.modalToggle(wallpaperPicker); }
    }
    IpcHandler {
        target: "power"
        function toggle(): void { root.modalToggle(powerMenu, "right"); }
    }
    IpcHandler {
        target: "quicksettings"
        function toggle(): void { root.modalToggle(quickSettings, "right"); }
        // debug/scripting: detail page (net | bt | sound | look) / confirm overlay
        function page(name: string): void { quickSettings.togglePage(name); }
        function confirm(): void { root.confirm("poweroff"); }
    }
    IpcHandler {
        target: "calendar"
        function toggle(): void { root.modalToggle(calendarPanel, "center", "calendar"); }
    }
    IpcHandler {
        target: "speedtest"
        function toggle(): void { root.modalToggle(speedTest); }
    }
    IpcHandler {
        target: "shortcuts"
        function toggle(): void { root.modalToggle(shortcuts); }
        function scene(): bool { return shortcutStage.expanded; }          // debug: is it open as a scene (glass)
    }
    IpcHandler {
        target: "activity"
        function toggle(): void { root.modalToggle(monitor); }
        function vital(v: string): void { monitor.selectVital(v); }      // debug: switch the detail page
    }
    IpcHandler {
        target: "audit"
        function toggle(): void { root.closeOverlays(softwareUpdate); softwareUpdate.toggleTab("security"); }
        function run(): void {
            root.closeOverlays(softwareUpdate);
            if (!softwareUpdate.shown || softwareUpdate.tab !== "security") softwareUpdate.toggleTab("security");
            securityAudit.run();
        }
        function start(): void { securityAudit.run(); }   // in the background, like the quick settings button
    }
    IpcHandler {
        target: "auth"
        function cancel(): void { authPrompt.cancel(); }
    }
    IpcHandler {
        target: "update"
        function toggle(): void { root.modalToggle(softwareUpdate); }
        function start(): void { softwareUpdate.start(false); }   // in the background, like the quick settings button
        function pause(): void { softwareUpdate.pause(); }
    }
    IpcHandler {
        target: "weather"
        function toggle(): void { root.modalToggle(weatherPanel, "center", "weather"); }
    }
    IpcHandler {
        target: "capture"
        function toggle(): void { root.modalToggle(capturePanel, "capture", "capture"); }
    }
    IpcHandler {
        target: "passwords"
        function toggle(): void { root.modalToggle(passwordsPanel, "capture", "passwords"); }
        function search(q: string): void { passwordsPanel.setQuery(q); }   // debug
    }
    IpcHandler {
        target: "media"
        function toggle(): void { root.modalToggle(mediaPanel, "center", "media"); }
    }
    IpcHandler {
        target: "notifications"
        function toggle(): void { root.modalToggle(notifCenter, "center", "notifications"); }
        function dnd(): void { notifStore.dnd = !notifStore.dnd; }
        function closeLatest(): void { notifStore.closeLatest(); }
        function closeAll(): void { notifStore.closeAll(); }
    }
    IpcHandler {
        target: "ai"
        function toggle(): void { Quickshell.execDetached([root.aiPanel]); }
        function ask(prompt: string): void { Quickshell.execDetached([root.aiPanel, prompt]); }
    }
}
