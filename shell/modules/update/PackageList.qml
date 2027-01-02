// =============================================================================
// Right side of the System sheet: every package of the system with its
// version. Scopes: what an update would change, the programs, and everything
// including the libraries they need - plus the security side
// (SecurityPanel.qml) and the AI (AiPanel.qml) as tabs of their own - and a
// search over all packages. A waiting update shows as "old → new" with the
// new version in the accent; in the first scope the programs one actually
// notices are tiles.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."
import "../monitor"

Item {
    id: list

    required property var backend      // SoftwareUpdate scope
    required property var auditor      // SecurityAudit scope
    property color cardBg: "transparent"
    property real overrun: 0           // how far the lists run on below this
    signal dismissed()

    // Picked by hand; until then the updates, or the programs without any
    readonly property string picked: backend.tab
    property string query: ""
    readonly property string scope: query !== "" ? "all"
        : picked !== "" ? picked
        : gained.length > 0 ? "restart"
        : backend.pending > 0 ? "updates" : "programs"
    // Tabs that are no list of packages
    readonly property bool panelled: scope === "security" || scope === "ai"

    AiStatus { id: aiStatus }

    readonly property var packages: backend.packages
    readonly property var updates: packages.filter(p => p.to !== "")
    readonly property var programs: packages.filter(p => p.kind !== "library")
    // What the waiting restart changes
    readonly property var gained: backend.gain?.packages ?? []
    readonly property var scopes: [
        ...(gained.length > 0 ? [{ k: "restart", label: "With the restart", n: gained.length }] : []),
        { k: "updates", label: "Updates", n: updates.length },
        { k: "security", label: "Security", n: auditor.openItems.length },
        { k: "ai", label: "AI", n: aiStatus.connected },
        { k: "programs", label: "Programs", n: programs.length },
        { k: "all", label: "All packages", n: packages.length }
    ]

    // The packages one notices get a tile each, in this order
    readonly property var headliners: [
        ["linux", "Linux"], ["hyprland", "Hyprland"], ["quickshell", "Quickshell"], ["mesa", "Mesa"],
        ["systemd", "systemd"], ["nix", "Nix"], ["google-chrome", "Chrome"], ["zen-beta", "Zen"],
        ["claude-code", "Claude Code"], ["codex", "Codex"], ["antigravity-cli", "Antigravity"], ["steam", "Steam"], ["discord", "Discord"],
        ["spotify", "Spotify"], ["vscode", "VS Code"], ["kitty", "kitty"], ["sukashi-terminal", "Sukashi Terminal"], ["isola-terminal", "Sukashi Terminal"], ["neovim", "Neovim"], ["pipewire", "PipeWire"]
    ]
    readonly property var tiles: {
        const out = [];
        if (scope === "restart") {
            // What was fixed here, then what one notices
            for (const p of gained) if (p.fixes > 0) out.push({ name: p.name, label: p.name, version: p.version, to: p.to, fixes: p.fixes });
            for (const [name, label] of headliners) {
                const p = gained.find(p => p.name === name && !p.fixes);
                if (p) out.push({ name: name, label: label, version: p.version, to: p.to });
            }
            return out.slice(0, 8);
        }
        if (scope !== "updates") return [];
        for (const [name, label] of headliners) {
            const p = updates.find(p => p.name === name && p.kind !== "flatpak");
            if (p) out.push({ name: name, label: label, version: p.version, to: p.to });
        }
        for (const p of updates)
            if (p.kind === "flatpak") out.push({ name: p.name, label: p.name, version: p.version, to: p.to });
        return out.slice(0, 8);
    }
    readonly property var rows: {
        if (query !== "") {
            // Names that start with the query first
            const q = query.toLowerCase();
            const hits = packages.filter(p => p.name.toLowerCase().includes(q));
            const rank = p => (p.name.toLowerCase().startsWith(q) ? 0 : 2) + (p.kind === "library" ? 1 : 0);
            return hits.sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name));
        }
        if (scope === "restart") return gained.filter(p => !tiles.some(t => t.name === p.name && t.version === p.version))
            .map(p => Object.assign({ kind: "library" }, p));
        if (scope === "programs") return programs;
        if (scope === "all") return packages;
        if (panelled) return [];
        return updates.filter(p => !tiles.some(t => t.name === p.name));
    }

    function takeFocus() { search.takeFocus(); }
    function setQuery(t) { search.setText(t); }
    onScopeChanged: { if (scope === "ai") aiStatus.refresh(); grid.positionViewAtBeginning(); fade.restart(); }
    onQueryChanged: grid.positionViewAtBeginning()

    RowLayout {
        id: tools
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 10
        readonly property bool tight: width < 1200     // a small screen: the chips come first
        Repeater {
            model: list.scopes
            delegate: Plate {
                id: chip
                glassRole: Plate.Dense
                required property var modelData
                readonly property bool on: list.scope === modelData.k
                implicitWidth: chipRow.implicitWidth + (tools.tight ? 34 : 44)
                implicitHeight: 56
                radius: Theme.pill
                color: on ? Theme.fill : list.cardBg
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                scale: chipArea.pressed ? 0.95 : 1
                Behavior on scale { Spring { kind: "press" } }
                HoverGlow { onAccent: chip.on }
                RowLayout {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        text: chip.modelData.label
                        color: chip.on ? Theme.accentFg : Theme.text
                        Behavior on color { ColorAnimation { duration: Theme.animBase } }
                        font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                    }
                    Text {
                        text: chip.modelData.n
                        color: chip.on ? Theme.accentFg : Theme.textDim
                        Behavior on color { ColorAnimation { duration: Theme.animBase } }
                        opacity: chip.on ? 0.7 : 1
                        font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                    }
                }
                MouseArea {
                    id: chipArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { search.clear(); list.backend.tab = chip.modelData.k; search.takeFocus(); }
                }
            }
        }
        Item { Layout.fillWidth: true }
        SearchPill {
            id: search
            placeholder: tools.tight ? "Search…" : "Search packages…"
            Layout.preferredWidth: tools.tight ? Math.max(200, tools.width - 835) : implicitWidth
            onTextChanged: list.query = text.trim()
            onKeyPressed: ev => {
                if (ev.key !== Qt.Key_Escape) return;
                if (text !== "") clear();
                else list.dismissed();
                ev.accepted = true;
            }
        }
    }

    SecurityPanel {
        anchors.fill: grid
        overrun: list.overrun
        auditor: list.auditor
        cardBg: list.cardBg
        opacity: list.scope === "security" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
    }

    AiPanel {
        anchors.fill: grid
        overrun: list.overrun
        status: aiStatus
        auditor: list.auditor
        backend: list.backend
        cardBg: list.cardBg
        opacity: list.scope === "ai" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
    }

    GridView {
        id: grid
        visible: !list.panelled
        anchors { left: parent.left; right: parent.right; top: tools.bottom; bottom: parent.bottom; topMargin: 24; bottomMargin: -list.overrun }
        bottomMargin: list.overrun
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: Math.floor(width / 3)
        cellHeight: 44
        model: list.rows
        NumberAnimation { id: fade; target: grid; property: "opacity"; from: 0; to: 1; duration: Theme.animSheet; easing.type: Easing.OutCubic }

        header: Item {
            width: grid.width
            height: list.tiles.length > 0 ? tileGrid.implicitHeight + 24 : 0
            GridLayout {
                id: tileGrid
                width: parent.width
                columns: 4
                uniformCellWidths: true
                columnSpacing: 18
                rowSpacing: 18
                Repeater {
                    model: list.tiles
                    delegate: Plate {
                        id: tile
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: Theme.milk ? 92 : 128
                        radius: Theme.slab(22)
                        color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : list.cardBg
                        ColumnLayout {
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            anchors.margins: Theme.milk ? 0 : 22
                            spacing: 4
                            Text {
                                Layout.fillWidth: true
                                text: tile.modelData.label
                                color: Theme.accent
                                elide: Text.ElideRight
                                font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: tile.modelData.to
                                color: Theme.text
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 16
                                elide: Text.ElideRight
                                font { family: Theme.font; pixelSize: 28; bold: true }
                            }
                            DimText {
                                Layout.fillWidth: true
                                text: "installed " + tile.modelData.version
                                    + (tile.modelData.fixes ? "  ·  󰒃 " + tile.modelData.fixes + " fixed" : "")
                                font.pixelSize: Theme.fontCaption - 2
                            }
                        }
                    }
                }
                // A short row still keeps the four columns
                Repeater {
                    model: list.tiles.length > 0 ? Math.max(0, 4 - list.tiles.length) : 0
                    delegate: Item { Layout.fillWidth: true }
                }
            }
        }

        delegate: Item {
            id: pkg
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            RowLayout {
                anchors.fill: parent
                anchors.rightMargin: pkg.index % 3 === 2 ? 0 : 44
                spacing: 12
                Text {
                    Layout.fillWidth: true
                    text: pkg.modelData.name
                    color: Theme.text
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                DimText {
                    visible: list.scope === "restart" && (pkg.modelData.fixes ?? 0) > 0
                    text: "󰒃 " + pkg.modelData.fixes + " fixed"
                    font.pixelSize: Theme.fontCaption - 2
                }
                DimText {
                    visible: pkg.modelData.kind === "flatpak"
                    text: "Flatpak"
                    font.pixelSize: Theme.fontCaption - 4
                }
                DimText {
                    Layout.maximumWidth: 200
                    text: pkg.modelData.version
                    font.pixelSize: Theme.fontCaption - 1
                }
                Text {
                    visible: pkg.modelData.to !== ""
                    Layout.maximumWidth: 200
                    text: "→ " + pkg.modelData.to
                    color: Theme.accent
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
                }
            }
        }
    }
    ScrollPill {
        flickable: grid
        visible: grid.visible && range > 1
        anchors { top: grid.top; bottom: grid.bottom; left: grid.right; leftMargin: (44 - width) / 2 }
    }
    DimText {
        anchors { top: grid.top; left: parent.left; topMargin: 6 }
        visible: !list.panelled && list.rows.length === 0 && list.tiles.length === 0
        text: list.packages.length === 0 ? "Reading the installed packages…"
            : list.query !== "" ? "No package called “" + list.query + "”"
            : list.backend.st.available === false ? "Everything is up to date" : "Not checked for updates yet"
        font.pixelSize: Theme.fontBody
    }
}
