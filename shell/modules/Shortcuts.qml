// =============================================================================
// Keyboard shortcut sheet (SUPER+K, keyboard icon in the bar):
// a fullscreen modal (ModalSheet) with every active Hyprland bind laid
// out as an Apple-style cheat sheet - grouped cards in three columns,
// keycaps right-aligned, one search field that filters the whole sheet
// while you type. The data comes from keybindings-list.py, which reads
// the bind lines of the Hyprland config.
// Milk: a switch in the head between this list and the keyboard itself
// (shortcuts/KeyboardView.qml); the choice is remembered.
// Esc, a click on the scrim, or the IPC toggle closes it.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"
import "../services"
import "../liquid"
import "shortcuts"

Scope {
    id: sc

    property bool shown: false
    signal dismissed()              // left by Esc or a click beside it: the owner closes it
    property var sections: []       // [{title, rows: [{label, combos: [[key...]]}]}]
    property string query: ""
    readonly property int columnCount: 3
    property string view: "keyboard"          // keyboard | list
    readonly property bool drawn: Theme.milk && view === "keyboard"
    function pickView(v) { view = v; memory.setText(v + "\n"); }
    FileView {
        id: memory
        path: Theme.stateDir + "/shortcuts-view"
        printErrors: false
        onLoaded: if (["keyboard", "list"].includes(text().trim())) sc.view = text().trim()
    }

    function toggle() { if (shown) close(); else open(); }
    function open() {
        query = "";
        loader.running = true;      // re-read: the config may have changed
        shown = true;
    }
    function close() { shown = false; }

    Process {
        id: loader
        property string last: ""
        running: true               // once at startup, so the first opening has it
        command: ["python3", Theme.scripts + "/keybindings-list.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Unchanged: keep the cards, rebuilding them would make the
                // sheet collapse for a moment while it opens
                if (text === loader.last) return;
                try { sc.sections = JSON.parse(text); loader.last = text; }
                catch (e) { console.log("Shortcuts: could not parse bind list"); }
            }
        }
    }

    readonly property int total: sections.reduce((n, s) => n + s.rows.length, 0)

    // Every query word has to appear somewhere in the row (label, keys or
    // group title) - so "super shift screen" narrows down as expected
    readonly property var filtered: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w !== "");
        const out = [];
        for (const s of sections) {
            const rows = words.length === 0 ? s.rows : s.rows.filter(r => {
                const hay = (s.title + " " + r.label + " "
                    + r.combos.map(c => c.join(" ")).join(" ")).toLowerCase();
                return words.every(w => hay.indexOf(w) !== -1);
            });
            if (rows.length > 0) out.push({ title: s.title, rows: rows });
        }
        return out;
    }
    readonly property int matching: filtered.reduce((n, s) => n + s.rows.length, 0)

    // Greedy masonry: each group lands in the currently shortest column
    readonly property var columns: {
        const cols = [];
        const heights = [];
        for (let i = 0; i < columnCount; i++) { cols.push([]); heights.push(0); }
        for (const s of filtered) {
            let best = 0;
            for (let i = 1; i < columnCount; i++)
                if (heights[i] < heights[best]) best = i;
            cols[best].push(s);
            heights[best] += 3 + s.rows.length;   // header ≈ 3 rows
        }
        return cols;
    }

    Linger { id: linger; on: sc.shown }
    LazyLoader {
        active: linger.live && Looks.scene("shortcuts") === ""

        ModalSheet {
            id: win
            open: sc.shown
            sign: "shortcuts"
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "shortcuts"

            readonly property color capBg: Theme.veil(Theme.text, 0.10)
            readonly property color cardBg: Theme.veil(Theme.text, 0.05)
            readonly property int pad: 44
            readonly property int gap: 22
            readonly property int colW: (sheetWidth - 2 * pad - (sc.columnCount - 1) * gap) / sc.columnCount

            headroom: pad
            sheetWidth: Math.min(2000, roomX - 220)
            // (milk: one height for both views, so the head stays where it is)
            sheetHeight: Theme.milk ? Math.min(roomY - 160, header.implicitHeight + 28 + 2 * pad + Math.max(board.implicitHeight, longest))
                : Math.min(roomY - 160, header.implicitHeight + body.contentHeight + pad * 2 + 28)
            // The whole list, also while a search shows less of it
            property real longest: 0
            // (milk: the keyboard, from the title to its last row, in the middle of the screen. The list needs the height)
            placed: sc.drawn
            place: Math.max(40, (roomY - header.implicitHeight - 28 - board.implicitHeight) / 2)
            KeyMap { id: map; sections: sc.sections; query: sc.query }
            onDismissed: sc.dismissed()
            onFocusRequested: search.takeFocus()

            // ---- Header: eyebrow + title left, search pill right ----
            RowLayout {
                id: header
                Keys.onReleased: ev => map.release(ev.key)
                anchors { left: parent.left; right: parent.right; top: parent.top }
                anchors.margins: win.pad
                anchors.bottomMargin: 0
                spacing: 24

                ColumnLayout {
                    spacing: 4
                    Eyebrow { visible: !Theme.milk; text: "KEYBOARD"; accent: true }
                    Text {
                        text: "Shortcuts"
                        color: Theme.headline
                        font { family: Theme.headFont; pixelSize: Theme.milk ? 44 : Theme.fontDisplay; bold: true }
                    }
                    Text {
                        text: sc.query === ""
                            ? sc.total + " shortcuts"
                            : (sc.matching === 0 ? "No match"
                                : sc.matching + " of " + sc.total + " shortcuts")
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 3 }
                    }
                }

                Item { Layout.fillWidth: true }

                SegmentedPill {
                    visible: Theme.milk
                    Layout.alignment: Qt.AlignVCenter
                    glassRole: Plate.Dense
                    implicitWidth: 300
                    implicitHeight: 56
                    options: [{ key: "keyboard", label: "Keyboard" }, { key: "list", label: "List" }]
                    current: sc.view
                    onPicked: key => { sc.pickView(key); search.takeFocus(); }
                }
                SearchPill {
                    id: search
                    Layout.alignment: Qt.AlignVCenter
                    placeholder: "Search shortcuts…"
                    onTextChanged: sc.query = text
                    onKeyPressed: ev => {
                        if (ev.key === Qt.Key_Escape) {
                            if (sc.query !== "") search.clear();
                            else sc.dismissed();
                            ev.accepted = true;
                        } else if (sc.drawn) map.press(ev.key);
                    }
                }
            }

            KeyboardView {
                id: board
                map: map
                anchors { left: body.left; right: body.right; top: body.top }
                height: parent.height - body.y - win.pad
                enabled: sc.drawn
                visible: opacity > 0
                opacity: sc.drawn ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            }

            // ---- Body: three masonry columns of group cards ----
            EdgeFade {
                flickable: body
                z: 1
                anchors { left: body.left; right: body.right; bottom: body.bottom }
            }
            Flickable {
                id: body
                // Anchor the profile to the viewport while keycaps scroll.
                readonly property int glassRole: Plate.Dense
                enabled: !sc.drawn
                visible: opacity > 0
                opacity: sc.drawn ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                anchors {
                    left: parent.left; right: parent.right
                    top: header.bottom; bottom: parent.bottom
                    leftMargin: win.pad; rightMargin: win.pad
                    topMargin: 28; bottomMargin: Theme.milk ? -win.below : win.pad
                }
                bottomMargin: Theme.milk ? win.below + win.pad : 0
                contentWidth: width
                contentHeight: sc.matching === 0 ? 240 : cols.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                // Top fade hint once the sheet is scrolled
                Rectangle {
                    parent: body
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: 36
                    z: 10
                    visible: !Theme.milk
                    opacity: body.contentY > 4 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.skin.ground ?? Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.9) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                RowLayout {
                    id: cols
                    width: body.width
                    spacing: win.gap
                    onImplicitHeightChanged: if (sc.query === "") win.longest = Math.max(win.longest, implicitHeight)

                    Repeater {
                        model: sc.columns
                        delegate: ColumnLayout {
                            id: column
                            required property var modelData
                            Layout.preferredWidth: win.colW
                            Layout.maximumWidth: win.colW
                            Layout.alignment: Qt.AlignTop
                            spacing: win.gap

                            Repeater {
                                model: column.modelData
                                delegate: Plate {
                                    id: card
                                    readonly property bool skipGlassMap: true
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: cardCol.implicitHeight + (Theme.milk ? 16 : 40)
                                    radius: Theme.slab(22)
                                    color: Theme.milk ? Qt.rgba(0, 0, 0, 0) : win.cardBg

                                    ColumnLayout {
                                        id: cardCol
                                        anchors {
                                            left: parent.left; right: parent.right
                                            top: parent.top
                                            leftMargin: Theme.milk ? 10 : 22; rightMargin: Theme.milk ? 10 : 22; topMargin: Theme.milk ? 0 : 20
                                        }
                                        spacing: 2

                                        Eyebrow {
                                            text: card.modelData.title.toUpperCase()
                                            accent: true
                                            Layout.bottomMargin: 8
                                        }

                                        Repeater {
                                            model: card.modelData.rows
                                            delegate: Item {
                                                id: row
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: Theme.milk ? 36 : Math.max(40, combosRow.implicitHeight + 8)

                                                HoverField { anchors.leftMargin: -10; anchors.rightMargin: -10; radius: Theme.slab(12) }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    spacing: 14

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: row.modelData.label
                                                        color: Theme.text
                                                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
                                                        elide: Text.ElideRight
                                                    }

                                                    // Alternatives sit on one row, divided by a dim slash
                                                    Row {
                                                        id: combosRow
                                                        spacing: 8
                                                        Layout.alignment: Qt.AlignVCenter

                                                        Repeater {
                                                            model: row.modelData.combos
                                                            delegate: Row {
                                                                id: combo
                                                                required property var modelData
                                                                required property int index
                                                                spacing: 8

                                                                Text {
                                                                    visible: combo.index > 0
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    text: "/"
                                                                    color: Theme.textDim
                                                                    font { family: Theme.font; pixelSize: 14 }
                                                                }
                                                                Row {
                                                                    spacing: 4
                                                                    Repeater {
                                                                        model: combo.modelData
                                                                        delegate: Plate {
                                                                            id: cap
                                                                            required property string modelData
                                                                            required property int index
                                                                            readonly property bool isKey: index === combo.modelData.length - 1
                                                                            width: capText.implicitWidth + 18
                                                                            height: 30
                                                                            radius: 8
                                                                            color: win.capBg

                                                                            // Keycap lip
                                                                            Rectangle {
                                                                                visible: !Theme.milk
                                                                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                                                                anchors.leftMargin: 1; anchors.rightMargin: 1
                                                                                height: 2
                                                                                radius: 2
                                                                                color: win.capBg
                                                                            }
                                                                            Text {
                                                                                id: capText
                                                                                anchors.centerIn: parent
                                                                                anchors.verticalCenterOffset: -1
                                                                                text: cap.modelData
                                                                                color: cap.isKey ? Theme.text : Theme.textDim
                                                                                font {
                                                                                    family: Theme.font
                                                                                    pixelSize: 13
                                                                                    bold: cap.isKey
                                                                                    letterSpacing: 0.5
                                                                                }
                                                                            }
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Empty state
                Item {
                    anchors.fill: parent
                    visible: sc.matching === 0
                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰌌"
                            color: Theme.textDim
                            font { family: Theme.headFont; pixelSize: 56 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Nothing matches “" + sc.query + "”"
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.fontBody }
                        }
                    }
                }
            }
        }
    }
}
