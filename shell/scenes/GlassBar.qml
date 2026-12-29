// =============================================================================
// The bar in glass: no pills, only the things themselves, held together by the
// room between them. The time stands in the middle, the day before and the
// weather after it; left where you are and what plays, right the tools, how
// busy the machine is, how well it is, and its connections.
// Every part has a name (`part`): that is what grows into a scene when clicked.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import "../theme"
import "../liquid"
import "../modules"
import "../services"

Item {
    id: gb

    required property var shell         // Bar.qml
    readonly property real sign: 32
    readonly property var updater: shell.updater
    readonly property var auditor: shell.auditor

    function part(n) {
        return ({ launcher: logo, calendar: clock, center: clock, weather: weather, media: song.shown ? disc : note,
            notifications: bellMark, capture: capture, passwords: keys, net: link, bt: blue,
            shortcuts: board, system: workMark, security: score, cpu: loads.itemAt(0), mem: loads.itemAt(1), gpu: loads.itemAt(2) })[n] ?? gear;
    }
    Component.onCompleted: { for (const n of ["center", "capture", "right"]) shell.registerPill(n, gb); }

    // Empty room closes what is open
    MouseArea { anchors.fill: parent; enabled: gb.shell.overlayOpen; onClicked: gb.shell.dismissRequested() }

    component Bit: Sign {
        size: gb.sign
        on: false
        anchors.verticalCenter: parent?.verticalCenter
    }

    // ---- Left: where you are, and what plays ----
    Row {
        id: leftEnd
        anchors { left: parent.left; leftMargin: 34; verticalCenter: parent.verticalCenter }
        height: parent.height
        spacing: 26

        Item {
            id: logo
            width: 38; height: 38
            anchors.verticalCenter: parent.verticalCenter
            Item {
                id: logoBody
                anchors.fill: parent
                opacity: gb.shell.hiddenParts.includes("launcher") ? 0 : 1
                LogoMark { size: 38; color: Theme.text; raised: logoTouch.over }
            }
            Touch { id: logoTouch; of: logoBody; onClicked: gb.shell.launcherRequested() }
        }
        Item { width: 4; height: 1 }

        // The one you are on is the thick one, the others are thin and clear
        Repeater {
            model: 9
            Item {
                id: space
                required property int index
                readonly property bool here: Spaces.active === index + 1
                readonly property bool there: here || Spaces.exists(index + 1)
                property real room: there ? 1 : 0
                Behavior on room { Spring { kind: "glide" } }
                width: (numeral.implicitWidth + 26) * room - 26
                height: parent.height
                visible: room > 0.01
                opacity: room
                Item {
                    id: numeralBody
                    anchors.centerIn: parent
                    width: numeral.implicitWidth; height: numeral.implicitHeight
                    Word {
                        id: numeral
                        text: space.index + 1
                        size: 30
                        dim: !space.here
                        transformOrigin: Item.Center
                        scale: space.here ? 1.28 : 0.94
                        Behavior on scale { Spring { kind: "glide" } }
                    }
                }
                Touch { of: numeralBody; near: 1.18; onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (space.index + 1) + " })") }
            }
        }
        Repeater {
            model: Spaces.apps
            Bit {
                required property var modelData
                glyph: modelData.icon
                on: Spaces.active === modelData.ws
                visible: on || Spaces.exists(modelData.ws)
                onClicked: Quickshell.execDetached([Theme.scripts + "/" + modelData.run[0], ...modelData.run.slice(1)])
            }
        }
        Item { width: 14; height: 1 }

        // Nothing plays: a bare note
        Bit { id: note; visible: !song.shown; glyph: Settings.playerApp?.icon ?? "󰝚"; opacity: gb.shell.hiddenParts.includes("media") ? 0 : 1; onClicked: gb.shell.mediaRequested() }
        Item {
            id: song
            readonly property var player: SystemState.player
            readonly property bool shown: SystemState.playerTitle !== ""
            readonly property bool playing: SystemState.playerPlaying && shown
            readonly property bool hovered: songHover.hovered
            visible: shown
            height: parent.height
            width: row.width
            HoverHandler { id: songHover }
            Item {
                id: row
                width: controls.x + controls.width
                height: parent.height
                Item {
                    id: disc
                    width: 46; height: 46
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: gb.shell.hiddenParts.includes("media") ? 0 : song.playing ? 1 : 0.62
                    ClippingRectangle {
                        anchors { fill: parent; margins: 4 }
                        radius: 99
                        color: "transparent"
                        Image {
                            anchors.fill: parent
                            source: song.player?.trackArtUrl ?? ""
                            sourceSize: Qt.size(96, 96)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; retainWhileLoading: true; mipmap: true
                        }
                    }
                    Lens { rim: 4; radius: 99 }
                }
                Morph {
                    id: title
                    anchors { left: disc.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: { const t = SystemState.playerTitle; return t.length > 26 ? t.slice(0, 25).trim() + "…" : t; }
                    color: song.playing ? Theme.text : Theme.textDim
                    font { family: Theme.font; pixelSize: 22; weight: Font.Bold }
                }
                Row {
                    id: controls
                    property real t: song.hovered ? 1 : 0
                    Behavior on t { Spring { kind: "glide" } }
                    x: title.x + title.implicitWidth + 26 * t
                    width: implicitWidth * t
                    height: parent.height
                    opacity: Math.min(1, t)
                    visible: t > 0.01
                    spacing: 22
                    Bit { glyph: "󰒮"; on: true; onClicked: song.player?.previous() }
                    Bit { glyph: song.playing ? "󰏤" : "󰐊"; on: true; onClicked: song.player?.togglePlaying() }
                    Bit { glyph: "󰒭"; on: true; onClicked: song.player?.next() }
                }
                MouseArea {
                    width: title.x + title.implicitWidth; height: parent.height
                    cursorShape: Qt.PointingHandCursor
                    onClicked: gb.shell.mediaRequested()
                }
            }
        }
    }

    // Second to the time, but it has to be read over any picture
    readonly property color second: Theme.blend(Theme.textDim, Theme.text, 0.55)

    // ---- Middle: the time ----
    SystemClock { id: time; precision: SystemClock.Minutes }
    Item {
        id: middle
        // On a narrow screen it makes way for what is on the right, and leaves the
        // date out before it runs into the left
        readonly property real pushed: Math.max(0, gb.width / 2 + clock.width / 2 + (Settings.weather !== null ? 34 + weather.width : 0) + 40 - rightEnd.x)
        readonly property bool dated: gb.width / 2 - pushed - clock.width / 2 - 34 - day.implicitWidth - 40 > leftEnd.x + leftEnd.width
        width: parent.width; height: parent.height
        x: -pushed
        Behavior on x { Spring { kind: "glide" } }
        opacity: 1 - osd.t
        visible: opacity > 0.01

        Clockwork {
            id: clock
            anchors.centerIn: parent
            size: 46
            text: Qt.formatDateTime(time.date, "HH:mm")
            opacity: gb.shell.hiddenParts.includes("calendar") ? 0 : 1
        }
        Morph {
            id: day
            anchors { right: clock.left; rightMargin: 34; verticalCenter: parent.verticalCenter }
            text: Qt.locale("en_US").toString(time.date, "ddd d MMM")
            color: gb.second
            font { family: Theme.font; pixelSize: 24; weight: Font.Bold }
            opacity: middle.dated ? clock.opacity : 0
        }
        MouseArea {
            anchors { fill: clock; margins: -16; leftMargin: middle.dated ? -190 : -16 }
            cursorShape: Qt.PointingHandCursor
            onClicked: gb.shell.calendarRequested()
        }
        Row {
            id: weather
            visible: Settings.weather !== null
            anchors { left: clock.right; leftMargin: 34; verticalCenter: parent.verticalCenter }
            spacing: 10
            opacity: gb.shell.hiddenParts.includes("weather") ? 0 : SystemState.weatherText === "" || SystemState.weatherStale ? 0.6 : 1
            Morph { anchors.verticalCenter: parent.verticalCenter; text: SystemState.weatherText.split(" ")[0] || "󰖐"; color: Theme.text; font { family: Theme.font; pixelSize: 34; weight: Font.Bold } }
            Morph { anchors.verticalCenter: parent.verticalCenter; text: SystemState.weatherTemp + (SystemState.weatherText === "" ? "°" : ""); color: gb.second; font { family: Theme.font; pixelSize: 24; weight: Font.Bold } }
        }
        Touch { anchors.fill: weather; of: weather; onClicked: gb.shell.weatherRequested() }
    }

    // The volume, when a key changes it: the time gives way to a thread
    Item {
        id: osd
        readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
        property bool ready: false
        property real t: 0
        Behavior on t { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }
        function bump() { if (ready) { t = 1; rest.restart(); } }
        anchors.centerIn: parent
        width: 560; height: parent.height
        opacity: t
        visible: t > 0.01
        PwObjectTracker { objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }
        Timer { interval: 3000; running: true; onTriggered: osd.ready = true }
        Timer { id: rest; interval: 1500; onTriggered: osd.t = 0 }
        Connections { target: osd.audio; function onVolumeChanged() { osd.bump(); } function onMutedChanged() { osd.bump(); } }
        Bit { anchors.left: parent.left; live: false; on: !(osd.audio?.muted ?? false); glyph: osd.audio?.muted ? "󰝟" : "󰕾" }
        Thread {
            anchors { left: parent.left; right: parent.right; leftMargin: 52; rightMargin: 96; verticalCenter: parent.verticalCenter }
            value: Math.min(1, osd.audio?.volume ?? 0)
            frozen: osd.audio?.muted ?? false
            tone: Theme.text
        }
        Word { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(100 * (osd.audio?.volume ?? 0)); size: 30 }
    }

    // ---- Right: tools · load · health · connections ----
    Row {
        id: rightEnd
        anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter }
        height: parent.height
        spacing: 26

        // The bell hangs from its top and swings when something arrives
        Item {
            id: bell
            readonly property var store: gb.shell.notifStore
            readonly property bool fresh: (store?.unseen ?? 0) > 0 && !(store?.dnd ?? false)
            readonly property int count: store?.count ?? 0
            width: bellRow.width; height: parent.height
            Row {
                id: bellRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Sign {
                    id: bellMark
                    size: gb.sign; live: false
                    opacity: gb.shell.hiddenParts.includes("notifications") ? 0 : 1
                    on: bell.fresh || bellTouch.over
                    tone: bell.fresh ? Theme.accent : Theme.text
                    glyph: bell.store?.dnd ? "󰂛" : "󰂚"
                    transform: Rotation { id: swing; origin { x: bellMark.width / 2; y: 4 } }
                }
                Word {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: bell.count > 0
                    text: bell.count; size: 24; dim: !bell.fresh; tone: bellMark.tone
                }
            }
            SequentialAnimation {
                id: ring
                NumberAnimation { target: swing; property: "angle"; to: 24; duration: 90; easing.type: Easing.OutSine }
                NumberAnimation { target: swing; property: "angle"; to: -19; duration: 170; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: 13; duration: 160; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: -8; duration: 150; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: 4; duration: 140; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: 0; duration: 130; easing.type: Easing.OutSine }
            }
            Connections { target: bell.store; ignoreUnknownSignals: true; function onArrived() { if (!bell.store.dnd) ring.restart(); } }
            Touch { id: bellTouch; of: bellRow; onClicked: gb.shell.notificationsRequested() }
        }
        Item { width: 10; height: 1 }

        Bit { id: board; opacity: gb.shell.hiddenParts.includes("shortcuts") ? 0 : 1; glyph: "󰌌"; onClicked: gb.shell.shortcutsRequested() }
        Bit { id: keys; visible: Settings.passwords; opacity: gb.shell.hiddenParts.includes("passwords") ? 0 : 1; glyph: "󰌆"; onClicked: gb.shell.passwordsRequested() }
        Bit {
            glyph: SystemState.caffeineOn ? "󰅶" : "󰒲"
            on: SystemState.caffeineOn
            tone: on ? Theme.accent : Theme.text
            onClicked: {
                SystemState.caffeineOn = !SystemState.caffeineOn;
                Quickshell.execDetached([Theme.scripts + "/toggle-caffeine.sh"]);
            }
        }
        Bit {
            id: capture
            opacity: gb.shell.hiddenParts.includes("capture") ? 0 : 1
            on: SystemState.recOn || SystemState.recPending
            tone: on ? Theme.danger : Theme.text
            glyph: SystemState.recOn ? (over ? "󰓛" : "󰑊") : SystemState.recPending ? "󰑊" : "󰹑"
            onClicked: {
                if (SystemState.recOn) Quickshell.execDetached([Theme.scripts + "/capture.sh", "stop"]);
                else if (!SystemState.recPending) gb.shell.captureRequested();
            }
        }
        Word { visible: SystemState.recOn; anchors.verticalCenter: parent.verticalCenter; text: SystemState.recElapsed; size: 24; tone: Theme.danger }
        Item { width: 10; height: 1 }

        // Each sign is a vessel, as full as the machine is busy. The number
        // comes out under the pointer
        Repeater {
            id: loads
            model: [["󰻠", "cpu"], ["󰍛", "mem"], ["󰢮", "gpu"]]
            Item {
                id: load
                required property var modelData
                readonly property int value: SystemState[modelData[1]]
                property color tone: Theme.level((value - 40) / 55)
                width: loadRow.width; height: parent.height
                opacity: gb.shell.hiddenParts.includes(modelData[1]) ? 0 : 1
                Row {
                    id: loadRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8 * number.t
                    Vessel { text: load.modelData[0]; value: load.value / 100; tone: load.tone; font { pixelSize: gb.sign; bold: true } }
                    Item {
                        id: number
                        property real t: loadTouch.over ? 1 : 0
                        Behavior on t { Spring { kind: "glide" } }
                        anchors.verticalCenter: parent.verticalCenter
                        width: digits.implicitWidth * t; height: digits.implicitHeight
                        opacity: t
                        visible: t > 0.01
                        Word { id: digits; text: load.value; size: 26; tone: load.tone }
                    }
                }
                Touch { id: loadTouch; of: loadRow; near: 1.04; onClicked: gb.shell.activityRequested(load.modelData[1]) }
            }
        }
        Item { width: 10; height: 1 }

        // ---- Health: what waits or runs, and the score ----
        Row {
            id: work
            height: parent.height
            spacing: 10
            readonly property string mode: gb.updater?.mode ?? "unknown"
            readonly property bool busy: gb.updater?.working ?? false
            readonly property int pending: gb.updater?.pending ?? 0
            readonly property int days: gb.updater?.daysSince ?? -1
            readonly property real urgency: Math.max(0.35 + 0.3 * Math.min(1, pending / 200),
                days < 7 ? 0.35 + 0.3 * Math.max(0, days) / 7 : 0.65 + 0.35 * (days - 7) / 23)
            readonly property color tone: mode === "restart" ? Theme.accent : mode === "failed" ? Theme.level(1)
                : mode === "paused" ? Theme.level(0.6) : mode === "current" ? Theme.level(0)
                : mode === "available" || mode === "running" ? Theme.level(urgency) : Theme.text
            readonly property string action: mode === "running" ? (gb.updater.pausable ? "󰏤" : "") : mode === "restart" ? "󰜉"
                : busy ? "" : ({ paused: "󰐊", available: "󰇚", failed: "󰑐" })[mode] ?? ""
            Bit {
                id: workMark
                opacity: gb.shell.hiddenParts.includes("system") ? 0 : 1
                on: work.mode !== "unknown"
                tone: work.tone
                glyph: over && work.action !== "" ? work.action
                    : work.busy ? gb.updater?.activity[0] || "󰏗"
                    : ({ restart: "󰜉", failed: "󰀦", paused: "󰏤", available: work.pending > 0 ? "󰏗" : "󰣪" })[work.mode] ?? "󰏗"
                onClicked: if (work.action !== "") gb.updater.act(); else gb.shell.systemRequested()
            }
            Item {
                visible: work.busy || work.pending > 0 && work.mode === "available"
                anchors.verticalCenter: parent.verticalCenter
                width: workText.implicitWidth; height: workText.implicitHeight
                Word {
                    id: workText
                    size: 24; tone: work.tone
                    text: work.busy ? Math.round(100 * (gb.updater?.fillProgress ?? 0)) + "" : gb.updater?.count ?? ""
                }
                Touch { of: workText; onClicked: gb.shell.systemRequested() }
            }
        }
        Item {
            id: score
            readonly property var latest: gb.auditor?.latest ?? null
            readonly property bool exploited: (latest?.cves?.exploited ?? 0) > 0
            readonly property color tone: exploited ? Theme.level(1) : latest ? gb.auditor.scoreColor(latest.score) : Theme.text
            width: scoreRow.width; height: parent.height
            opacity: gb.shell.hiddenParts.includes("security") ? 0 : 1
            Row {
                id: scoreRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Bit { live: false; on: score.latest !== null; tone: score.tone; glyph: score.exploited ? "󰻌" : "󰒃" }
                Word { anchors.verticalCenter: parent.verticalCenter; visible: score.latest !== null; text: gb.updater?.nextScore ?? score.latest?.score ?? ""; size: 24; tone: score.tone }
            }
            Touch { of: scoreRow; onClicked: gb.shell.securityRequested() }
        }
        Item { width: 10; height: 1 }

        Bit {
            id: link
            opacity: gb.shell.hiddenParts.includes("net") ? 0 : 1
            on: SystemState.netKind !== "none"
            tone: SystemState.netKind === "none" ? Theme.level(1) : SystemState.netLimited ? Theme.level(0.65) : Theme.text
            glyph: SystemState.netKind === "ethernet" ? "󰈀" : SystemState.netKind === "wifi" ? "󰤨" : "󰤮"
            onClicked: gb.shell.settingsRequested("net")
        }
        Bit { id: blue; visible: SystemState.btOn; opacity: gb.shell.hiddenParts.includes("bt") ? 0 : 1; glyph: "󰂯"; on: SystemState.btConnected > 0; onClicked: gb.shell.settingsRequested("bt") }
        Bit {
            id: gear
            opacity: gb.shell.hiddenParts.includes("settings") ? 0 : 1
            glyph: "󰒓"
            on: true
            turn: over ? 45 : 0
            Behavior on turn { Spring { kind: "glide" } }
            onClicked: gb.shell.settingsRequested("")
        }
    }

    // The launcher's icons are ready before it opens: they rise with the light,
    // not in the order they were read in
    Item {
        visible: false
        Repeater {
            model: DesktopEntries.applications
            Image {
                required property var modelData
                sourceSize: Qt.size(320, 320)
                fillMode: Image.PreserveAspectFit
                asynchronous: true; mipmap: true
                source: modelData.icon ? Quickshell.iconPath(modelData.icon, "application-x-executable") : ""
            }
        }
    }
}
