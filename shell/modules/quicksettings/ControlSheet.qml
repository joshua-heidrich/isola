// =============================================================================
// Milk: the quick settings as a sheet over the whole screen, everything there is
// at one glance. Three columns that end on one line - connections and switches,
// sound and the assistant, the system - below them the looks, at the foot the
// account and the ways to leave.
//
// A page (net | bt | sound | look) opens in the same sheet: the head and the two
// cards for the connections stay where they are, the other pages line up below
// them, and the page stands beside. Appearance has the big preview there instead.
// State and requests are those of QuickSettings.qml (`panel`). What is asked for from here closes this
// sheet itself, and Esc there comes back to the same page (shell.qml, lead()).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import "../../theme"
import "../../liquid"
import "../../services"
import ".."

ModalSheet {
    id: sheet

    required property var panel
    readonly property string at: panel.page
    readonly property bool front: at === ""
    onAtChanged: turn()
    readonly property int col: Math.floor((field - 2 * gutter) / 3)
    readonly property int gutter: 36
    readonly property int gap: 12

    sign: "settings"
    WlrLayershell.namespace: "glass-sheet"
    // (with a little room around it for what comes closer at the edge)
    readonly property int rim: 8
    readonly property int field: sheetWidth - 2 * rim
    sheetWidth: Math.min(1400, roomX - 120) + 2 * rim
    sheetHeight: Math.min(roomY - 164, 860)
    // The shared connection card anchors the two rows of switches below.
    // Track the sheet transform as well as layout changes during arrival.
    glassBox: {
        const zoom = sheet.magnification * sheet.unit;
        if (zoom <= 0 || sheet.width <= 0 || sheet.height <= 0 || !Theme.milk)
            return Qt.rect(0, 0, 0, 0);
        return connections.mapToItem(null, 0, 0, connections.width, connections.height);
    }
    glassStrength: switches.there * leftPage.there
    onDismissed: panel.close()
    onFocusRequested: keys.forceActiveFocus()

    component Group: Eyebrow {
        Layout.leftMargin: 6
        Layout.preferredHeight: 28
        verticalAlignment: Text.AlignVCenter
    }
    component Pair: RowLayout { Layout.fillWidth: true; spacing: sheet.gap; uniformCellSizes: true }
    component Column: ColumnLayout { width: sheet.col; spacing: sheet.gap }
    // A page of the sheet: there, or on its way
    component Leaf: Item {
        id: leaf
        property bool on: false
        property real way: 18
        // (without a size its layer would be empty)
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        visible: there > 0
        enabled: on
        property real there: on ? 1 : 0
        opacity: Theme.milk ? 1 : there
        layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
        layer.effect: CodeFade { strength: leaf.there; least: Theme.milk ? 0.02 : 0.5 }      // (its pictures: Arrival.turn())
        transform: Translate { x: leaf.on ? 0 : leaf.way; Behavior on x { Spring { kind: "smooth" } } }
        // Milk: in depth. A page comes from in front, and what it was opened from steps back
        property bool deep: false
        scale: !Theme.milk || on ? 1 : deep ? 1.045 : 0.965
        Behavior on scale { enabled: Theme.milk; Spring { kind: "smooth" } }
        // (milk: the one before goes first, its pictures would come back with those of this one)
        Behavior on there {
            id: turn        // (targetValue: `on` may not have reached the durations yet)
            SequentialAnimation {
                PauseAnimation { duration: Theme.milk && turn.targetValue > 0 && leaf.there === 0 ? 30 : 0 }
                NumberAnimation { duration: turn.targetValue > 0 ? Theme.animBase : Theme.milk ? 60 : Theme.animFast; easing.type: Easing.OutCubic }
            }
        }
    }
    component Card: NavCard {
        property string leads: "-"
        readonly property bool here: sheet.at === leads
        chosen: here
        grouped: true
        listed: !sheet.front
        onClicked: sheet.panel.page = leads
    }

    Item {
        id: keys
        anchors { fill: parent; leftMargin: sheet.rim; rightMargin: sheet.rim }
        focus: true
        Keys.onPressed: ev => {
            if (!sheet.front && (ev.key === Qt.Key_Escape || ev.key === Qt.Key_Backspace)) {
                sheet.panel.page = "";
                ev.accepted = true;
            }
        }

        // ---- Head: always the same place, the way back beside it ----
        Item {
            id: head
            width: parent.width
            height: 92
            Plate {
                width: 44; height: 44; radius: 22
                y: title.y + (title.height - height) / 2
                color: Theme.card
                opacity: sheet.front ? 0 : 1
                visible: opacity > 0
                scale: back.pressed ? 0.9 : sheet.front ? 0.7 : 1
                // (comes once the title has made room, and is gone before that comes back)
                Behavior on opacity {
                    id: coming
                    SequentialAnimation {
                        PauseAnimation { duration: coming.targetValue > 0 ? 110 : 0 }
                        NumberAnimation { duration: coming.targetValue > 0 ? Theme.animBase : 70; easing.type: Easing.OutCubic }
                    }
                }
                Behavior on scale { Spring { kind: "press" } }
                HoverGlow { reach: 60 }
                Text {
                    anchors { centerIn: parent; horizontalCenterOffset: -1 }
                    text: "󰅁"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 26 }
                }
                MouseArea { id: back; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: sheet.panel.page = "" }
            }
            CrossText {
                id: title
                x: sheet.front ? 4 : 62
                Behavior on x {
                    id: moving
                    SequentialAnimation { PauseAnimation { duration: moving.targetValue < 60 ? 60 : 0 } Spring { kind: "snappy" } }
                }
                text: ({ net: "Internet", bt: "Bluetooth", sound: "Sound", look: "Appearance" })[sheet.at] ?? "Settings"
                color: Theme.headline
                font { family: Theme.headFont; pixelSize: 44; bold: true }
            }
        }

        // ---- Left: what stays, and below it the switches or the other pages ----
        Leaf {
            id: leftPage
            on: sheet.at !== "look"
            way: -18
            y: head.height
            width: sheet.col
            height: parent.height - y

            Column {
                id: stay
                Group { text: sheet.front ? "CONNECTIONS" : "SETTINGS" }
                CardGroup {
                    id: connections
                    glassRole: sheet.front ? Plate.PairedRows : Plate.Control
                    seamless: true
                    bare: !sheet.front
                    Card {
                        readonly property var links: sheet.panel.links
                        sharedFill: connections.sharedFill
                        leads: "net"
                        icon: links.netLines.length > 0 ? links.netLines[0].icon : "󰤮"
                        sign: links.wifiRow ? "wifi" : "globe"
                        title: links.wifiRow ? "Wi-Fi" : "Internet"
                        subtitle: links.wifiRow && !links.wifiEnabled ? "Off" : links.netSummary
                        on: links.wifiRow ? links.wifiEnabled : links.netLines.length > 0
                        switchable: links.wifiRow
                        onSwitched: links.setWifi(!links.wifiEnabled)
                    }
                    Card {
                        readonly property var links: sheet.panel.links
                        sharedFill: connections.sharedFill
                        leads: "bt"
                        icon: links.btPowered ? "󰂯" : "󰂲"
                        sign: "bluetooth"
                        title: "Bluetooth"
                        subtitle: links.btSummary
                        on: links.btPowered
                        switchable: links.btKnown && links.btAvailable
                        onSwitched: links.setBluetooth(!links.btPowered)
                    }
                }
            }
            Leaf {
                id: switches
                on: sheet.front || sheet.at === "look"       // (there all of the column leaves)
                way: 0
                y: stay.implicitHeight + sheet.gap
                Column {
                    Pair {
                        ToggleTile { icon: "󰔎"; label: "Night light"; tone: Theme.says(Theme.warm); on: SystemState.nightlightOn; onClicked: sheet.panel.toggleNightlight() }
                        ToggleTile { icon: "󰅶"; label: "Caffeine"; on: SystemState.caffeineOn; onClicked: sheet.panel.toggleCaffeine() }
                    }
                    Pair {
                        ToggleTile {
                            icon: sheet.panel.notifStore?.dnd ? "󰂛" : "󰂚"
                            label: "Quiet"
                            on: sheet.panel.notifStore?.dnd ?? false
                            onClicked: if (sheet.panel.notifStore) sheet.panel.notifStore.dnd = !sheet.panel.notifStore.dnd
                        }
                        ToggleTile {
                            icon: "󰖔"
                            label: "Dark"
                            on: !Theme.lightScheme
                            onClicked: sheet.panel.look.pickTheme(Theme.lightScheme ? "dark" : "light")
                        }
                    }
                }
            }
            Leaf {
                on: !sheet.front && sheet.at !== "look"
                deep: true
                way: 0
                y: stay.implicitHeight + sheet.gap
                Column {
                    CardGroup {
                        bare: true
                        Card {
                            leads: "sound"
                            icon: "󰕾"
                            title: "Sound"
                            subtitle: sheet.panel.sound.shortName(sheet.panel.sound.sink) || "Output and input"
                        }
                        Card {
                            leads: "look"
                            icon: "󰏘"
                            title: "Appearance"
                            subtitle: sheet.panel.look.summary
                        }
                    }
                }
            }
        }

        // ---- The front: the other two columns, the looks, the foot ----
        Leaf {
            on: sheet.front
            way: -18
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom }

            Column {
                x: sheet.col + sheet.gutter
                Group { text: "SOUND" }
                LevelPill {
                    node: sheet.panel.sound.sink
                    maxVol: 1.5
                    device: sheet.panel.sound.shortName(sheet.panel.sound.sink)
                    expandable: true
                    onExpandClicked: sheet.panel.page = "sound"
                }
                LevelPill {
                    node: sheet.panel.sound.source
                    mic: true
                    device: sheet.panel.sound.shortName(sheet.panel.sound.source)
                    expandable: true
                    onExpandClicked: sheet.panel.page = "sound"
                }
                Group { visible: Settings.ai; text: "ASSISTANT" }
                // One of them, never several: segments of one bar and not tiles that go on and off
                SegmentedPill {
                    visible: Settings.ai
                    Layout.fillWidth: true
                    // (as high as the two rows of tiles beside it)
                    implicitHeight: 2 * 84 + sheet.gap
                    tall: true
                    color: Theme.card
                    options: sheet.panel.assistants
                    current: SystemState.aiProvider
                    onPicked: key => SystemState.setAiProvider(key)
                }
            }

            Column {
                x: 2 * (sheet.col + sheet.gutter)
                Group { text: "SYSTEM" }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: sheet.gap
                    rowSpacing: sheet.gap
                    uniformCellWidths: true
                    Repeater {
                        model: [["CPU", "cpu"], ["Memory", "mem"], ["GPU", "gpu"]]
                        StatTile {
                            required property var modelData
                            readonly property int load: SystemState[modelData[1]]
                            label: modelData[0]
                            value: load + "%"
                            part: load / 100
                            alarm: (load - 40) / 55
                            tone: Theme.level(alarm)
                            live: sheet.panel.expanded
                            onClicked: sheet.panel.activityRequested(modelData[1])
                        }
                    }
                    StatTile {
                        readonly property var latest: sheet.panel.auditBackend?.latest ?? null
                        label: "Security"
                        value: latest ? String(latest.score) : "–"
                        part: latest ? latest.score / 100 : 0
                        alarm: latest ? sheet.panel.auditBackend.scoreAlarm(latest.score) : 0
                        tone: latest ? sheet.panel.auditBackend.scoreColor(latest.score) : Theme.textDim
                        live: sheet.panel.expanded
                        onClicked: sheet.panel.securityRequested()
                    }
                }
                CardGroup {
                    UpdateRow {
                        upd: sheet.panel.updateBackend
                        auditor: sheet.panel.auditBackend
                        scored: false
                        grouped: true
                        onOpened: sheet.panel.systemRequested()
                    }
                    NavCard {
                        grouped: true
                        icon: "󰓅"
                        title: "Speed test"
                        subtitle: "How fast the line is"
                        onClicked: sheet.panel.speedtestRequested()
                    }
                }
            }

            ColumnLayout {
                id: looks
                y: 28 + 4 * sheet.gap + 356 - 36 + 24
                width: parent.width
                spacing: sheet.gap
                Group { text: "APPEARANCE" }
                readonly property var all: Looks.names.length > 1 ? Looks.names.filter(n => Looks.label(n) !== "").slice(0, 9) : []
                // What can be switched right here (dark and night light are above), and the way to all of it
                RowLayout {
                    visible: looks.all.length < 2
                    Layout.fillWidth: true
                    spacing: sheet.gutter
                    RowLayout {
                        Layout.fillWidth: false
                        Layout.preferredWidth: 2 * sheet.col + sheet.gutter
                        spacing: sheet.gap
                        uniformCellSizes: true
                        ToggleTile {
                            icon: "󰃠"; label: "HDR"; on: sheet.panel.look.hdr
                            onClicked: { const l = sheet.panel.look; l.hdr = !l.hdr; l.run("toggle-hdr.sh", l.hdr ? "on" : "off"); }      // (optimistic)
                        }
                        ToggleTile { icon: "󰘇"; label: "Corners"; on: Theme.screenCorners; onClicked: sheet.panel.look.run("toggle-corners.sh", Theme.screenCorners ? "off" : "on") }
                        ToggleTile { icon: "󰍹"; label: "CRT"; on: Theme.crtFilter; onClicked: sheet.panel.look.run("toggle-crt.sh", Theme.crtFilter ? "off" : "on") }
                    }
                    NavCard {
                        Layout.fillWidth: false
                        Layout.preferredWidth: sheet.col
                        implicitHeight: 84
                        icon: "󰏘"
                        title: "More"
                        subtitle: sheet.panel.look.summary
                        onClicked: sheet.panel.page = "look"
                    }
                }
                // Looks that were added (services/Looks.qml) come in its place
                RowLayout {
                    visible: looks.all.length > 1
                    Layout.fillWidth: true
                    spacing: 16
                    uniformCellSizes: true
                    Repeater {
                        model: looks.all.length > 1 ? looks.all : []
                        LookTile {
                            required property string modelData
                            kind: modelData
                            wall: sheet.panel.look.wall
                            look: Looks.load(modelData)
                            label: Looks.label(modelData)
                            noted: true; note: Looks.experimental(modelData) ? "Experimental" : ""
                            on: Looks.on(modelData)
                            onClicked: sheet.panel.look.run("bar-style.sh", modelData)
                        }
                    }
                    // Everything else about it
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 132
                        scale: more.pressed ? 0.95 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        Plate {
                            width: parent.width
                            height: 84
                            radius: Theme.slab(16)
                            color: Theme.card
                            HoverGlow { reach: 90 }
                            Text {
                                anchors.centerIn: parent
                                text: "󰏘"
                                color: Theme.text
                                font { family: Theme.font; pixelSize: 30 }
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Math.round(104 - height / 2)      // (LookTile.qml)
                            text: "More"
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
                        }
                        MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; onClicked: sheet.panel.page = "look" }
                    }
                }
            }

            Footer {
                id: footer
                y: looks.y + looks.implicitHeight + 26
                width: parent.width
                accountWidth: sheet.col
                Component.onCompleted: refresh()
                onManaged: sheet.panel.close()
                onPower: action => sheet.panel.power(action)
            }
        }

        // ---- The pages, beside the column that stays ----
        Item {
            x: sheet.col + sheet.gutter
            y: head.height
            width: parent.width - x
            height: parent.height - y
            NetPage {
                room: Math.max(0, sheet.below - 24)
                links: sheet.panel.links
                current: sheet.at === "net"
                onSpeedtestRequested: sheet.panel.speedtestRequested()
            }
            BluetoothPage { room: Math.max(0, sheet.below - 24); links: sheet.panel.links; current: sheet.at === "bt" }
            SoundPage { room: Math.max(0, sheet.below - 24); devices: sheet.panel.sound; current: sheet.at === "sound" }
        }

        // ---- Appearance: on the left what it will look like ----
        Leaf {
            on: sheet.at === "look"
            way: -18
            deep: true
            y: head.height
            width: Math.round((parent.width - sheet.gutter) * 0.53)
            height: parent.height - y
            Group { id: seen; height: 28; x: 6; text: look.peekKind !== "" ? "PREVIEW" : "NOW" }
            LookPreview {
                id: big
                y: seen.height + sheet.gap
                width: parent.width
                height: Math.round(width * 9 / 16)
                wall: look.wall
                kind: look.peekKind !== "" ? look.peekKind : Looks.name
                material: look.peekMaterial !== "" ? look.peekMaterial
                    : Looks.materials(kind).includes(Theme.surfaceMode) ? Theme.surfaceMode : Looks.materials(kind)[0]
            }
            Text {
                id: name
                anchors { top: big.bottom; topMargin: 26; left: parent.left; leftMargin: 6 }
                text: Looks.label(big.kind)
                color: Theme.headline
                font { family: Theme.headFont; pixelSize: 40; bold: true }
            }
            Text {
                anchors { top: name.bottom; topMargin: 4; left: name.left }
                text: Looks.materialName(big.material, big.kind) + "  ·  " + (Theme.lightScheme ? "Light" : "Dark")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
        }
        Item {
            x: Math.round((parent.width - sheet.gutter) * 0.53) + sheet.gutter
            y: head.height
            width: parent.width - x
            height: parent.height - y
            LookPage {
                id: look
                room: Math.max(0, sheet.below - 24)
                current: sheet.at === "look"
                onNightlight: sheet.panel.toggleNightlight()
            }
        }
    }
}
