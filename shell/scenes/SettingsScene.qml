// =============================================================================
// Quick settings scene: the machine at one glance, without a frame around any of
// it. At the top how busy it is, in digits that fill up, and the gear that came
// out of the bar with the state of the system; below what can be switched, what
// can be heard, and the way out. Internet, Bluetooth, sound and appearance have a
// page of their own, set in large type: what is chosen is thick, the rest thin.
// =============================================================================
import QtQuick
import Quickshell
import "../theme"
import "../liquid"
import "../modules"
import "../services"

Scene {
    id: s
    readonly property var d: panel
    readonly property var links: d.links
    readonly property var upd: d.updateBackend
    readonly property var latest: d.auditBackend?.latest ?? null
    readonly property real side: 0.075 * w
    readonly property real span: w - 2 * side
    readonly property real col: span / 6       // everything on the main page stands on these
    readonly property bool main: d.page === ""

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Escape || ev.key === Qt.Key_Backspace) { if (!main) d.page = ""; else if (ev.key === Qt.Key_Escape) d.close(); }
        else return;
        ev.accepted = true;
    }

    // ---- Words of which one is chosen ----
    component Choices: Row {
        id: choices
        property var options: []            // [{ key, label }]
        property string current: ""
        property real size: 60
        property bool able: true
        signal picked(string key)
        spacing: 0.95 * size
        Repeater {
            model: choices.options
            Item {
                id: opt
                required property var modelData
                readonly property bool on: modelData.key === choices.current
                width: optWord.implicitWidth; height: 1.35 * choices.size
                Item {
                    id: optBody
                    anchors.fill: parent
                    Word {
                        id: optWord
                        anchors.verticalCenter: parent.verticalCenter
                        text: opt.modelData.label; size: choices.size; dim: !opt.on
                        opacity: choices.able ? 1 : 0.6
                    }
                }
                Touch { of: optBody; enabled: choices.able; onClicked: choices.picked(opt.modelData.key) }
            }
        }
    }

    // ---- How loud ----
    component Level: Item {
        id: level
        property var node: null
        property bool mic: false
        property real ceil: 1
        property string name: ""
        signal opened()
        readonly property var audio: node?.audio ?? null
        readonly property real vol: audio?.volume ?? 0
        readonly property bool muted: audio?.muted ?? false
        height: 150
        Sign {
            id: ear
            y: 0; size: 84
            on: !level.muted
            glyph: level.mic ? (level.muted ? "󰍭" : "󰍬") : level.muted ? "󰝟" : level.vol < 0.005 ? "󰕿" : level.vol < 0.5 ? "󰖀" : "󰕾"
            onClicked: if (level.audio) level.audio.muted = !level.audio.muted
        }
        Thread {
            id: thread
            anchors { left: parent.left; right: parent.right; leftMargin: 150; rightMargin: 190 }
            y: 6; height: 100
            thick: held ? 12 : 9
            r: held ? 38 : 30
            value: Math.min(1, level.vol)
            frozen: level.muted
            held: drag.pressed
            tone: Theme.text
        }
        MouseArea {
            id: drag
            anchors { fill: thread; margins: -16 }
            cursorShape: Qt.PointingHandCursor
            function to(x) {
                if (!level.audio) return;
                level.audio.muted = false;
                level.audio.volume = Math.max(0, Math.min(1, (x - 16 - thread.r) / (thread.width - 2 * thread.r)));
            }
            onPressed: ev => to(ev.x)
            onPositionChanged: ev => { if (pressed) to(ev.x); }
            onWheel: ev => {
                if (!level.audio) return;
                level.audio.muted = false;
                level.audio.volume = Math.max(0, Math.min(level.ceil, level.vol + (ev.angleDelta.y > 0 ? 0.05 : -0.05)));
            }
        }
        Word { anchors.right: parent.right; y: 18; text: Math.round(100 * level.vol); size: 68; dim: level.muted }
        Item {
            id: where
            x: 150; y: 108; width: whereRow.width; height: 44
            visible: level.name !== ""
            Row { id: whereRow; spacing: 14; Word { text: level.name; size: 32; dim: true } Word { text: "󰅂"; size: 32; dim: true } }
            Touch { of: whereRow; onClicked: level.opened() }
        }
    }

    // ================================================================ main ====
    // ---- The system: the gear, and how it is ----
    Flight {
        id: hero
        x: s.side; y: 210
        width: gear.implicitWidth; height: gear.implicitHeight
        opacity: s.main || !s.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        visible: opacity > 0.01
        Word {
            id: gear
            text: "󰒓"; size: 360; font.letterSpacing: 0
            property real spin: 0
            rotation: 150 * (hero.grown - 1) + spin
            NumberAnimation on spin { running: SystemState.systemBusy && s.open; from: 0; to: 360; duration: 14000; loops: Animation.Infinite }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { s.d.close(); s.d.systemRequested(); } }
    }
    Rise {
        present: s.main
        x: s.side + s.col; y: 236
        width: 2 * s.col - 60; height: 330
        Column {
            spacing: 14
            width: parent.width
            Word { width: parent.width; text: s.upd?.briefTitle ?? "System"; size: 76; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.95 }
            Word {
                width: parent.width; size: 32; dim: true; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1.15
                text: (s.upd?.brief ?? "").replace(/\s*·\s*/g, ", ")
                tone: s.upd?.mode === "failed" ? Theme.danger : Theme.text
            }
            Row {
                topPadding: 22
                spacing: 60
                Item {
                    id: todo
                    readonly property string mode: s.upd?.mode ?? ""
                    visible: !!s.upd && (!s.upd.busy || s.upd.pausable)
                    width: todoRow.width; height: 60
                    Row {
                        id: todoRow
                        spacing: 18
                        Word { anchors.verticalCenter: parent.verticalCenter; size: 52; tone: todoName.tone; text: s.upd?.busy ? "󰏤" : todo.mode === "restart" ? "󰜉" : todo.mode === "failed" ? "󰑐" : todo.mode === "paused" ? "󰐊" : "󰇚" }
                        Word { id: todoName; anchors.verticalCenter: parent.verticalCenter; size: 44; tone: todo.mode === "current" ? Theme.text : Theme.accent; text: s.upd?.busy ? "Pause" : todo.mode === "restart" ? "Restart" : todo.mode === "failed" ? "Try again" : todo.mode === "paused" ? "Go on" : "Update" }
                    }
                    Touch { of: todoRow; onClicked: s.upd.act() }
                }
                Item {
                    visible: s.latest !== null
                    width: scoreRow.width; height: 60
                    Row {
                        id: scoreRow
                        spacing: 18
                        Word { anchors.verticalCenter: parent.verticalCenter; size: 52; text: "󰒃"; tone: scoreText.tone }
                        Word { id: scoreText; anchors.verticalCenter: parent.verticalCenter; size: 44; text: s.latest?.score ?? ""; tone: s.latest ? s.d.auditBackend.scoreColor(s.latest.score) : Theme.text }
                    }
                    Touch { of: scoreRow; onClicked: { s.d.close(); s.d.systemRequested(); } }
                }
            }
        }
        // How far it is, while something runs
        Rectangle {
            visible: s.upd?.fillActive ?? false
            y: 330; height: 10; radius: 5
            width: Math.max(10, parent.width * (s.upd?.fillProgress ?? 0))
            Behavior on width { SmoothedAnimation { velocity: -1; duration: 600 } }
            color: s.upd?.fillTone ?? Theme.accent
        }
    }

    // ---- How busy ----
    Repeater {
        model: [["CPU", "cpu"], ["Memory", "mem"], ["GPU", "gpu"]]
        Rise {
            id: load
            required property var modelData
            required property int index
            readonly property int value: SystemState[modelData[1]]
            present: s.main
            depth: 1.4
            x: s.side + (index + 3) * s.col; y: 236
            width: s.col - 40; height: 300
            Item {
                id: loadBody
                anchors.fill: parent
                Vessel {
                    x: -8; y: -50
                    text: load.value; value: load.value / 100
                    tone: Theme.level((load.value - 40) / 55)
                    font { pixelSize: 220; weight: Font.ExtraBold; letterSpacing: -14 }
                }
                Word { y: 218; text: load.modelData[0]; size: 38; dim: true }
            }
            Touch { of: loadBody; near: 1.04; onClicked: { s.d.close(); s.d.activityRequested(load.modelData[1]); } }
        }
    }

    // ---- What can be switched ----
    Repeater {
        model: [
            { k: "net", name: "Internet", nav: true }, { k: "bt", name: "Bluetooth", nav: true }, { k: "night", name: "Night light" },
            { k: "awake", name: "Awake" }, { k: "quiet", name: "Quiet" }, { k: "theme", name: "" }
        ]
        Rise {
            id: sw
            required property var modelData
            required property int index
            readonly property string k: modelData.k
            readonly property bool on: k === "net" ? s.links.netLines.length > 0 : k === "bt" ? s.links.btPowered : k === "night" ? SystemState.nightlightOn
                : k === "awake" ? SystemState.caffeineOn : k === "quiet" ? s.d.notifStore?.dnd ?? false : true
            readonly property string glyph: k === "net" ? s.links.netLines[0]?.icon ?? "󰤮" : k === "bt" ? (on ? "󰂯" : "󰂲") : k === "night" ? "󰔎"
                : k === "awake" ? "󰅶" : k === "quiet" ? (on ? "󰂛" : "󰂚") : Theme.lightScheme ? "󰖙" : "󰖔"
            present: s.main
            x: s.side + index * s.col; y: 730
            width: s.col - 30; height: 300
            function flip() {
                if (k === "net") s.d.page = "net";
                else if (k === "bt") { if (s.links.btAvailable) s.links.setBluetooth(!on); }
                else if (k === "night") { SystemState.nightlightOn = !SystemState.nightlightOn; Quickshell.execDetached([Theme.scripts + "/toggle-nightlight.sh"]); }
                else if (k === "awake") { SystemState.caffeineOn = !SystemState.caffeineOn; Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]); }
                else if (k === "quiet") { if (s.d.notifStore) s.d.notifStore.dnd = !on; }
                else s.d.look.pickTheme(Theme.lightScheme ? "dark" : "light");
            }
            Sign { glyph: sw.glyph; size: 150; on: sw.on; onClicked: sw.flip() }
            Item {
                y: 196; width: nameRow.width; height: 52
                Row { id: nameRow; spacing: 14; Word { text: sw.modelData.name || (Theme.lightScheme ? "Light" : "Dark"); size: 38; dim: !sw.on } Word { visible: !!sw.modelData.nav; text: "󰅂"; size: 34; dim: true } }
                Touch { of: nameRow; onClicked: if (sw.modelData.nav) s.d.page = sw.k; else sw.flip() }
            }
            Word { y: 248; width: parent.width; visible: !!sw.modelData.nav; text: sw.k === "net" ? s.links.netSummary : s.links.btSummary; size: 28; dim: true }
        }
    }

    // ---- What can be heard ----
    Rise {
        present: s.main
        x: s.side; y: 1140; width: 3 * s.col - 110; height: 150
        Level {
            node: s.d.sound.sink
            width: parent.width; ceil: 1.5; name: s.d.sound.shortName(node) || "Output"; onOpened: s.d.page = "sound"
        }
    }
    Rise {
        present: s.main
        x: s.side + 3 * s.col; y: 1140; width: 3 * s.col; height: 150
        Level {
            node: s.d.sound.source
            width: parent.width; mic: true; name: s.d.sound.shortName(node) || "Input"; onOpened: s.d.page = "sound"
        }
    }

    // ---- Look, AI, account, and the way out ----
    Repeater {
        model: [["look", "Appearance"], ["ai", "Assistant"], ["who", "Google"]]
        Rise {
            id: more
            required property var modelData
            required property int index
            readonly property string k: modelData[0]
            present: s.main && (k !== "ai" || Settings.ai)
            x: s.side + index * s.col; y: 1440; width: s.col - 40; height: 110
            Item {
                id: moreBody
                width: Math.max(moreRow.width, moreSub.width); height: 110
                Row { id: moreRow; spacing: 14; Word { text: more.modelData[1]; size: 38 } Word { text: "󰅂"; size: 34; dim: true } }
                Word {
                    id: moreSub
                    y: 54; width: Math.min(implicitWidth, more.width); size: 28; dim: true
                    text: more.k === "look" ? s.d.look.summary.replace(/\s*·\s*/g, ", ") : more.k === "ai" ? SystemState.aiProviderVendors[SystemState.aiProvider] ?? ""
                        : s.d.account.googleAccount !== "" ? s.d.account.googleAccount.split("@")[0] : s.d.account.known ? "Sign in" : "Checking"
                }
            }
            Touch {
                of: moreBody
                onClicked: {
                    if (more.k !== "who") { s.d.page = more.k; return; }
                    Quickshell.execDetached([Theme.scripts + "/google-account.sh", "manage"]);
                    s.d.close();
                }
            }
        }
    }
    Repeater {
        model: [["󰌾", "lock"], ["󰗽", "logout"], ["󰤄", "suspend"], ["󰜉", "reboot"], ["󰐥", "poweroff"]]
        Rise {
            required property var modelData
            required property int index
            present: s.main
            x: s.side + 3 * s.col + index * (3 * s.col - width) / 4; y: 1436
            width: way.implicitWidth; height: way.implicitHeight
            Sign { id: way; glyph: parent.modelData[0]; size: 92; on: false; onClicked: s.d.power(parent.modelData[1]) }
        }
    }

    // =============================================================== pages ====
    Rise {
        present: !s.main
        x: s.side - 20; y: 180; width: 1800; height: 180
        depth: 1.6
        Item {
            id: back
            width: backRow.width; height: 180
            Row {
                id: backRow
                spacing: 40
                Word { text: "󰅁"; size: 130; font.letterSpacing: 0 }
                Word { text: ({ net: "Internet", bt: "Bluetooth", sound: "Sound", look: "Appearance", ai: "Assistant" })[s.d.page] ?? ""; size: 150 }
            }
            Touch { of: backRow; near: 1.02; onClicked: s.d.page = "" }
        }
    }

    // ---- Internet ----
    Rise {
        present: s.d.page === "net"
        x: s.side + 150; y: 500; width: s.span - 150; height: 700
        Column {
            spacing: 60
            Repeater {
                model: s.links.netLines.length > 0 ? s.links.netLines : [{ icon: "󰤮", label: s.links.netKnown ? "No connection" : "Checking" }]
                Row {
                    required property var modelData
                    spacing: 50
                    Word { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.icon; size: 200; font.letterSpacing: 0 }
                    Word { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.label; size: 110 }
                }
            }
            Row {
                topPadding: 60
                spacing: 150
                Sign { glyph: s.links.wifiEnabled ? "󰖩" : "󰤮"; size: 120; label: "Wi-Fi"; labelSize: 38; on: s.links.wifiEnabled; onClicked: s.links.setWifi(!s.links.wifiEnabled) }
                Sign { glyph: "󰓅"; size: 120; label: "Speed test"; labelSize: 38; onClicked: { s.d.close(); s.d.speedtestRequested(); } }
            }
        }
    }

    // ---- Assistant ----
    Column {
        x: s.side + 150; y: 500
        spacing: 40
        Repeater {
            model: Settings.ai ? SystemState.aiProviders : []
            Rise {
                id: maker
                required property string modelData
                readonly property bool on: SystemState.aiProvider === modelData
                present: s.d.page === "ai"
                width: makerName.implicitWidth; height: 150
                Word { id: makerName; text: SystemState.aiProviderVendors[maker.modelData]; size: 120; dim: !maker.on }
                Touch { of: makerName; near: 1.03; onClicked: SystemState.setAiProvider(maker.modelData) }
            }
        }
    }

    // ---- Bluetooth ----
    Rise {
        present: s.d.page === "bt"
        x: s.w - s.side - 220; y: 190; width: 220; height: 220
        Sign { glyph: s.links.btPowered ? "󰂯" : "󰂲"; size: 130; label: s.links.btPowered ? "On" : "Off"; labelSize: 38; on: s.links.btPowered; live: s.links.btAvailable; onClicked: s.links.setBluetooth(!s.links.btPowered) }
    }
    Column {
        x: s.side + 150; y: 500
        spacing: 34
        Repeater {
            model: s.links.btPowered && s.links.btDevices.length > 0 ? s.links.btDevices.slice(0, 9)
                : [{ name: !s.links.btKnown ? "Checking" : !s.links.btAvailable ? "Not available" : s.links.btPowered ? "Nothing paired" : "Switched off", none: true }]
            Rise {
                id: dev
                required property var modelData
                readonly property bool busy: s.links.btBusyMac !== "" && s.links.btBusyMac === modelData.mac
                present: s.d.page === "bt"
                width: devRow.width; height: 96
                Row {
                    id: devRow
                    spacing: 40
                    Word { anchors.verticalCenter: parent.verticalCenter; visible: !dev.modelData.none; text: dev.modelData.connected ? "󰂱" : "󰂯"; size: 70; font.letterSpacing: 0; dim: !dev.modelData.connected }
                    Word { anchors.verticalCenter: parent.verticalCenter; text: dev.modelData.name; size: 72; dim: !dev.modelData.connected }
                    Word { anchors.verticalCenter: parent.verticalCenter; visible: dev.busy || !!dev.modelData.connected; text: dev.busy ? "one moment" : "connected"; size: 34; dim: true }
                }
                Touch { of: devRow; near: 1.03; enabled: !dev.modelData.none; onClicked: s.links.toggleDevice(dev.modelData) }
            }
        }
    }

    // ---- Sound ----
    Repeater {
        model: 2
        Item {
            id: part
            required property int index
            readonly property bool out: index === 0
            readonly property var node: out ? s.d.sound.sink : s.d.sound.source
            x: out ? s.side : s.w - s.side - width; y: 520
            width: 0.46 * s.span
            Rise {
                present: s.d.page === "sound"
                width: part.width; height: 230
                Word { text: part.out ? "Output" : "Input"; size: 48; dim: true }
                Level { y: 110; width: part.width; node: part.node; mic: !part.out; ceil: part.out ? 1.5 : 1 }
            }
            Column {
                y: 330
                spacing: 26
                Repeater {
                    model: part.out ? s.d.sound.sinks : s.d.sound.sources
                    Rise {
                        id: gear2
                        required property var modelData
                        present: s.d.page === "sound"
                        width: part.width; height: 72
                        Word { id: gearName; width: Math.min(implicitWidth, parent.width); text: s.d.sound.name(gear2.modelData); size: 48; dim: part.node !== gear2.modelData }
                        Touch { of: gearName; near: 1.03; onClicked: s.d.sound.use(gear2.modelData) }
                    }
                }
            }
        }
    }

    // ---- Appearance ----
    Column {
        x: s.side + 150; y: 480
        spacing: 48
        component Line: Rise {
            id: line
            property string name
            property alias options: pick.options
            property alias current: pick.current
            property alias able: pick.able
            signal picked(string key)
            present: s.d.page === "look"
            width: s.span - 150; height: 86
            Word { anchors.verticalCenter: parent.verticalCenter; text: line.name; size: 40; dim: true }
            Choices { id: pick; x: 440; anchors.verticalCenter: parent.verticalCenter; size: 64; onPicked: k => line.picked(k) }
        }
        Line {
            name: "Surface"
            options: ["glass", "blur", "solid", "flat"].map(k => ({ key: k, label: k.charAt(0).toUpperCase() + k.slice(1) }))
            current: Theme.surfaceMode
            onPicked: k => s.d.look.pickSurface(k)
        }
        Line {
            name: "Design"
            options: s.d.page === "look" ? Looks.names.filter(n => n === "pills" || Looks.load(n)).map(n => ({ key: n, label: n === "pills" ? "Isola" : Looks.load(n).label })) : []
            current: Theme.barStyle
            onPicked: k => s.d.look.run("bar-style.sh", k)
        }
        Line { name: "Theme"; options: [{ key: "dark", label: "Dark" }, { key: "light", label: "Light" }]; current: Theme.lightScheme ? "light" : "dark"; onPicked: k => s.d.look.pickTheme(k) }
        Line { name: "Filter"; options: [{ key: "off", label: "None" }, { key: "on", label: "CRT" }]; current: Theme.crtFilter ? "on" : "off"; onPicked: k => s.d.look.run("toggle-crt.sh", k) }
        Line { name: "Scale"; options: s.d.look.scales; current: s.d.look.displayScale; onPicked: k => { s.d.look.displayScale = k; Quickshell.execDetached([Theme.scripts + "/display-scale.sh", "set", k]); } }
        Line { name: "Corners"; options: [{ key: "off", label: "Square" }, { key: "on", label: "Round" }]; current: Theme.screenCorners ? "on" : "off"; onPicked: k => s.d.look.run("toggle-corners.sh", k) }
        Line { name: "Light"; options: [{ key: "off", label: "Standard" }, { key: "on", label: "HDR" }]; current: s.d.look.hdr ? "on" : "off"; onPicked: k => { s.d.look.hdr = k === "on"; s.d.look.run("toggle-hdr.sh", k); } }
    }
}
