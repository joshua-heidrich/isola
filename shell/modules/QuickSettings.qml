// =============================================================================
// Quick settings island (Dynamic Island from the system pill): a control
// center in one glance, with everything else one step behind it.
//   main page (parts under quicksettings/)
//     load      CPU, RAM, GPU as rings: the load pill, grown up
//     switches  Internet and Bluetooth lead to their pages; night light,
//               caffeine, do not disturb and the theme switch right here
//     sound     output and input level, the arrow leads to the devices
//     system    updates + security score, the update button
//     AI        provider as a segmented control (sukashi.ai.enable)
//     look      the current look; leads to surface, theme, filter, contrast,
//               scale, corners, HDR
//     footer    Google account, lock / log out / suspend / restart / power off
//   detail pages: net | bt | sound | look. They slide in over the main page
//   and the island springs to their height.
// The accent marks what is on and nothing else. Escape or Backspace goes back
// one page, then closes.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"
import "../liquid"
import "../services"
import "./quicksettings"

IslandPanel {
    id: qsPanel
    sign: page === "net" || page === "bt" ? page : "settings"

    scene: "settings"
    // For a look that draws the same state itself (Looks.scene)
    readonly property alias links: linkState
    readonly property alias sound: soundState
    readonly property alias look: lookPage
    readonly property alias account: footer

    // SecurityAudit scope, wired up by the shell
    property var auditBackend: null
    property var updateBackend: null   // SoftwareUpdate scope
    property var notifStore: null      // NotificationStore (do not disturb)
    signal speedtestRequested()
    signal systemRequested()           // system row: open the System sheet
    signal securityRequested()         // the score: its security page
    signal activityRequested(string vital)   // a load ring: the Activity sheet
    // Destructive actions confirm via the global PowerConfirm overlay
    signal confirmRequested(string action)

    property string startPage: ""      // the page it opens on
    // "" = main page
    property string page: ""
    readonly property var pageItem: page === "net" ? netPage : page === "bt" ? btPage
        : page === "sound" ? soundPage : page === "look" ? lookPage : mainPage
    function togglePage(name) { page = page === name ? "" : name; }

    panelWidth: 600
    // Never taller than the space above the screen edge; the page scrolls
    // when it outgrows that
    panelHeight: Math.min((host ? host.height : 1600) - 120, pageItem.fullHeight)
    focusTarget: content
    // Milk: a sheet over the whole screen (ControlSheet.qml)
    sheet: Theme.milk
    Linger { id: linger; on: qsPanel.shown }
    LazyLoader {
        active: qsPanel.sheet && linger.live
        // (`shown` holds on for as long as an island takes to close)
        ControlSheet { panel: qsPanel; open: qsPanel.expanded }
    }
    cascade: pageItem.column

    onAboutToOpen: {
        page = startPage;
        linkState.refresh();
        footer.refresh();
        auditBackend.refreshLatest();
        updateBackend.refresh();
        updateBackend.check(3600);
    }

    Links { id: linkState }
    SoundDevices { id: soundState }

    function toggleNightlight() {
        SystemState.nightlightOn = !SystemState.nightlightOn;   // optimistic
        Quickshell.execDetached([Theme.scripts + "/toggle-nightlight.sh"]);
    }
    function toggleCaffeine() {
        SystemState.caffeineOn = !SystemState.caffeineOn;       // optimistic
        Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
    }
    readonly property var assistants: SystemState.aiProviders.map(p => ({
        key: p,
        label: SystemState.aiProviderVendors[p],
        icon: "󰞷",
        logo: SystemState.aiProviderLogos[p] ?? ""
    }))

    // The power actions close the panel first, so a confirmed lock or
    // suspend does not leave it open
    function power(action) {
        // (a sheet hands over to the next one, called from where the pointer is, and closes with that)
        if (!sheet) close();
        confirmRequested(action);
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true

        Keys.onPressed: ev => {
            if (qsPanel.page !== "" && (ev.key === Qt.Key_Escape || ev.key === Qt.Key_Backspace)) {
                qsPanel.page = "";
                ev.accepted = true;
            }
        }

        QsPage {
            id: mainPage
            root: true
            current: qsPanel.page === ""
            animated: qsPanel.expanded

            // ---- Load ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: [
                        { icon: "󰻠", label: "CPU", key: "cpu" },
                        { icon: "󰍛", label: "Memory", key: "mem" },
                        { icon: "󰢮", label: "GPU", key: "gpu" }
                    ]
                    LoadTile {
                        required property var modelData
                        icon: modelData.icon
                        label: modelData.label
                        load: SystemState[modelData.key]
                        live: qsPanel.expanded && !qsPanel.sheet      // (hidden behind the sheet it would still draw)
                        onClicked: { qsPanel.close(); qsPanel.activityRequested(modelData.key); }
                    }
                }
            }

            // ---- Switches: two wide cards that lead on, four small tiles ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 10
                    NavCard {
                        icon: linkState.netLines.length > 0 ? linkState.netLines[0].icon : "󰤮"
                        sign: linkState.wifiRow ? "wifi" : "globe"
                        title: linkState.wifiRow ? "Wi-Fi" : "Internet"
                        subtitle: linkState.wifiRow && !linkState.wifiEnabled ? "Off" : linkState.netSummary
                        on: linkState.wifiRow ? linkState.wifiEnabled : linkState.netLines.length > 0
                        switchable: linkState.wifiRow
                        onSwitched: linkState.setWifi(!linkState.wifiEnabled)
                        onClicked: qsPanel.page = "net"
                    }
                    NavCard {
                        icon: linkState.btPowered ? "󰂯" : "󰂲"
                        sign: "bluetooth"
                        title: "Bluetooth"
                        subtitle: linkState.btSummary
                        on: linkState.btPowered
                        switchable: linkState.btKnown && linkState.btAvailable
                        onClicked: qsPanel.page = "bt"
                        onSwitched: linkState.setBluetooth(!linkState.btPowered)
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    columns: 2
                    rowSpacing: 10
                    columnSpacing: 10
                    ToggleTile {
                        icon: "󰔎"
                        label: "Night light"
                        on: SystemState.nightlightOn
                        onClicked: qsPanel.toggleNightlight()
                    }
                    ToggleTile {
                        icon: "󰅶"
                        label: "Caffeine"
                        on: SystemState.caffeineOn
                        onClicked: qsPanel.toggleCaffeine()
                    }
                    ToggleTile {
                        icon: qsPanel.notifStore?.dnd ? "󰂛" : "󰂚"
                        label: "Quiet"
                        on: qsPanel.notifStore?.dnd ?? false
                        onClicked: if (qsPanel.notifStore) qsPanel.notifStore.dnd = !qsPanel.notifStore.dnd
                    }
                    ToggleTile {
                        icon: Theme.lightScheme ? "󰖙" : "󰖔"
                        label: Theme.lightScheme ? "Light" : "Dark"
                        onClicked: lookPage.pickTheme(Theme.lightScheme ? "dark" : "light")
                    }
                }
            }

            // ---- Sound ----
            LevelPill {
                Layout.topMargin: 4
                node: soundState.sink
                maxVol: 1.5
                device: soundState.shortName(soundState.sink)
                expandable: true
                onExpandClicked: qsPanel.page = "sound"
            }
            LevelPill {
                Layout.bottomMargin: 4
                node: soundState.source
                mic: true
                device: soundState.shortName(soundState.source)
                expandable: true
                onExpandClicked: qsPanel.page = "sound"
            }

            // ---- System, AI, look ----
            UpdateRow {
                upd: qsPanel.updateBackend
                auditor: qsPanel.auditBackend
                onOpened: { qsPanel.close(); qsPanel.systemRequested(); }
            }
            SegmentedPill {
                visible: Settings.ai
                color: Theme.card
                Layout.fillWidth: true
                options: qsPanel.assistants
                current: SystemState.aiProvider
                onPicked: key => SystemState.setAiProvider(key)
            }
            NavCard {
                icon: "󰏘"
                title: "Appearance"
                subtitle: lookPage.summary
                onClicked: qsPanel.page = "look"

                // The colors the wallpaper gave the theme
                Row {
                    spacing: -9
                    Repeater {
                        model: [Theme.accent, Theme.textDim, Theme.surfaceAlt]
                        Rectangle {
                            required property color modelData
                            width: 26
                            height: width
                            radius: Theme.pill
                            color: modelData
                            border.width: 2
                            border.color: Theme.themeBg
                        }
                    }
                }
            }

            Footer {
                id: footer
                Layout.topMargin: 6
                onManaged: qsPanel.close()
                onPower: action => qsPanel.power(action)
            }
        }

        NetPage {
            id: netPage
            links: linkState
            current: qsPanel.page === "net"
            animated: qsPanel.expanded
            onBack: qsPanel.page = ""
            onSpeedtestRequested: { qsPanel.close(); qsPanel.speedtestRequested(); }
        }
        BluetoothPage {
            id: btPage
            links: linkState
            current: qsPanel.page === "bt"
            animated: qsPanel.expanded
            onBack: qsPanel.page = ""
        }
        SoundPage {
            id: soundPage
            devices: soundState
            current: qsPanel.page === "sound"
            animated: qsPanel.expanded
            onBack: qsPanel.page = ""
        }
        LookPage {
            id: lookPage
            onNightlight: qsPanel.toggleNightlight()
            current: qsPanel.page === "look"
            animated: qsPanel.expanded
            onBack: qsPanel.page = ""
        }
    }
}
