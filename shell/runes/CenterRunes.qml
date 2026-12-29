// Launcher, time, date, weather, notifications, music. The volume takes the
// place of the song for a moment while a key changes it.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Pipewire
import "../theme"
import "../services"
import "../tiles"
import "../tiles/Sun.js" as Sun
import "../tiles/Tones.js" as Tones
TileGroup {
    id: center
    required property var shell          // Bar.qml, takes the requests
    readonly property var notifStore: shell.notifStore
    readonly property real textRoom: shell.narrow ? 118 : 210
    gap: 4; tall: Theme.barHeight
    function part(name) { return ({ launcher: mark, calendar: leaf, weather: sky, notifications: bell, media: music })[name] ?? null; }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var sun: Sun.now(clock.date, Settings.weather)

    Sign { id: mark; onClicked: center.shell.launcherRequested()
        Rune { name: "isola"; color: mark.stroke; light: mark.light; strength: mark.strength; run: mark.run; y: -1.5 * mark.live } }

    // ---- Time: the light of the day on its way over the horizon ----
    Sign {
        id: time
        width: 184
        onClicked: center.shell.calendarRequested()
        readonly property real u: 2 * center.sun.along - 1
        readonly property color gold: center.sun.day ? (Theme.lightBase ? "#b87400" : "#ffd58a") : Theme.lightBase ? "#5a68a8" : "#dbe4ff"
        Rune { name: "orbit"; color: time.stroke; light: time.light; strength: 0.34 + 0.4 * time.live; run: time.run; fade: 0.5 }
        Rune { name: "horizon"; y: 27; color: time.stroke; strength: 0.4 + 0.4 * time.live; fade: 1 }
        Item { x: 82 * time.u; y: 26 - 52 * (1 - Math.pow(Math.abs(time.u), 3.2))
            Rune { name: center.sun.day ? "sunlet" : "moonlet"; color: time.gold; fade: 0.9; rotation: center.sun.day ? 45 * time.live : -14 * time.live } }
        RuneText { y: 8; text: Qt.formatDateTime(clock.date, "HH:mm"); size: 27; color: time.ink }
    }

    // ---- Date: a ring of twelve marks, the month is lit ----
    Sign {
        id: leaf
        width: 66
        onClicked: center.shell.calendarRequested()
        Item { rotation: 30 * leaf.live
            Repeater { model: 12
                Rune { required property int index; readonly property bool now: index === clock.date.getMonth()
                    name: "mark"; rotation: index * 30 + 15; color: now ? leaf.light : leaf.stroke; fade: 1; strength: now ? 1 : 0.34 + 0.3 * leaf.live; size: now ? 1.07 : 1 } } }
        RuneText { y: -3; text: clock.date.getDate(); size: 20; color: leaf.ink }
        RuneText { y: 13.5; text: clock.date.toLocaleDateString(Qt.locale(), "ddd").replace(".", ""); size: 7.5; gap: 2; color: leaf.stroke }
    }

    // ---- Weather ----
    Fold {
        id: sky
        on: Settings.weather !== null
        gap: 4; tall: Theme.barHeight
        Sign {
            id: air
            width: 78
            readonly property string kind: SystemState.weatherSky
            readonly property bool clear: kind === "sunny"
            readonly property string sign: clear ? (center.sun.day ? "sun" : "moon") : kind === "fog" ? "fog" : "cloud"
            opacity: SystemState.weatherText === "" || SystemState.weatherStale ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            onClicked: center.shell.weatherRequested()
            property real fall: 0
            NumberAnimation on fall { running: air.live > 0.01; from: 0; to: 1; duration: 1500; loops: Animation.Infinite }
            Rune { name: air.sign; x: air.clear ? 0 : -2 * air.live; y: air.sign === "cloud" ? 3 : 0; color: air.stroke; light: air.light; strength: air.strength; run: air.run; fade: air.sign === "cloud" ? 0.8 : 0.5
                rotation: air.sign === "sun" ? 22.5 * air.live : 0 }
            Rune { visible: air.kind === "partly" && center.sun.day; name: "glimpse"; x: 2 + 2 * air.live; y: 3; color: air.stroke; strength: air.strength; fade: 1 }
            Rune { visible: air.kind === "storm"; name: "bolt"; x: 29; y: 15; color: Theme.level(0.4); fade: 1
                SequentialAnimation on strength { running: air.live > 0.3; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 60 } NumberAnimation { to: 1; duration: 50 } NumberAnimation { to: 0.4; duration: 90 } NumberAnimation { to: 1; duration: 60 } PauseAnimation { duration: 1000 } } }
            // Rain and snow at both sides of the number
            Repeater {
                model: ["rain", "pour", "storm", "snow"].includes(air.kind) ? (air.kind === "pour" ? 8 : 6) : 0
                Rune { required property int index
                    readonly property bool snow: air.kind === "snow"
                    readonly property int side: index % 2 ? 1 : -1
                    readonly property real p: ((index * 0.618) % 1 + air.fall) % 1
                    visible: !(air.kind === "storm" && side > 0)
                    name: snow ? "flake" : "drop"; size: snow ? 1.1 : 0.9; fade: 1
                    x: side * (21 + 5 * (index >> 1)) - (snow ? 2 * Math.sin(6.28 * p) : 5 * p) + (side < 0 ? 4 : 0); y: 4 + 26 * p
                    color: air.light; strength: Math.sin(Math.PI * Math.min(1, 0.15 + p * 0.85)) * 0.9 } }
            RuneText { y: air.sign === "cloud" ? 14 : 0; x: air.sign === "moon" ? 6 : 1; text: SystemState.weatherTemp; size: air.sign === "sun" ? 13.5 : text.length > 3 ? 16.5 : 19; color: air.ink }
        }
    }

    // ---- Notifications ----
    Sign {
        id: bell
        readonly property int count: center.notifStore?.count ?? 0
        readonly property bool quiet: center.notifStore?.dnd ?? false
        readonly property bool fresh: (center.notifStore?.unseen ?? 0) > 0 && !quiet
        rest: fresh ? 1 : 0.72
        sat: fresh ? 1.1 : 0.7
        onClicked: center.shell.notificationsRequested()
        property real swing: 0
        property real lag: 0
        function ring() { a.restart(); b.restart(); }
        onHoveredChanged: if (hovered && !quiet) ring()
        component Swing: SequentialAnimation { id: q; property string prop; property real k: 1
            NumberAnimation { target: bell; property: q.prop; to: 13 * q.k; duration: 140; easing.type: Easing.OutSine }
            NumberAnimation { target: bell; property: q.prop; to: -10 * q.k; duration: 250; easing.type: Easing.InOutSine }
            NumberAnimation { target: bell; property: q.prop; to: 6.5 * q.k; duration: 240; easing.type: Easing.InOutSine }
            NumberAnimation { target: bell; property: q.prop; to: -3.5 * q.k; duration: 230; easing.type: Easing.InOutSine }
            NumberAnimation { target: bell; property: q.prop; to: 0; duration: 260; easing.type: Easing.InOutSine } }
        Swing { id: a; prop: "swing" }
        SequentialAnimation { id: b; PauseAnimation { duration: 90 } Swing { prop: "lag"; k: 1.6 } }
        Connections { target: center.notifStore; ignoreUnknownSignals: true; function onArrived() { if (!bell.quiet) { bell.ring(); bell.kindle(); } } }
        Item { y: -28; rotation: bell.swing; Rune { y: 28; name: "bell"; color: bell.stroke; light: bell.light; strength: bell.strength; run: bell.run } }
        Item { y: -28; rotation: bell.lag; Rune { y: 28; name: "clapper"; color: bell.stroke; strength: bell.strength; fade: 1 } }
        Rune { name: "slash"; color: bell.stroke; fade: 1; strength: bell.quiet ? 1 : 0; Behavior on strength { NumberAnimation { duration: 260 } } }
        RuneText { visible: bell.count > 0 && !bell.quiet; y: 2; text: bell.count; size: 18; color: bell.ink }
    }

    // ---- Music ----
    Item {
        id: music
        height: Theme.barHeight
        width: center.osd ? Math.max(230, song.width) : song.width
        Behavior on width { enabled: center.osdMoving; Spring { kind: "smooth" } }
        Sign {
            id: song
            readonly property var player: SystemState.player
            readonly property string title: SystemState.playerTitle
            readonly property string artist: player?.trackArtist ?? ""
            readonly property bool open: title !== ""
            readonly property bool playing: SystemState.playerPlaying && open
            property string shownTitle: title
            property string shownArtist: artist
            property real change: 0
            property real progress: 0
            Component.onCompleted: { shownTitle = title; shownArtist = artist; }
            onTitleChanged: late.restart()
            onArtistChanged: late.restart()
            Timer { id: late; interval: 60; onTriggered: if (song.title !== "") { if (song.shownTitle === "") { song.shownTitle = song.title; song.shownArtist = song.artist; } else if (song.shownTitle !== song.title || song.shownArtist !== song.artist) swap.restart(); } }
            SequentialAnimation { id: swap
                NumberAnimation { target: song; property: "change"; to: 1; duration: 260; easing.type: Easing.InCubic }
                ScriptAction { script: { song.shownTitle = song.title; song.shownArtist = song.artist; song.kindle(); } }
                NumberAnimation { target: song; property: "change"; to: 0; duration: 520; easing.type: Easing.OutCubic } }
            Timer { interval: 1000; running: song.playing; repeat: true; triggeredOnStart: true
                onTriggered: { const p = song.player; song.progress = p && p.length > 0 ? Math.max(0, Math.min(1, p.position / p.length)) : 0; } }
            readonly property real words: Math.max(118, name.length, by.length)
            readonly property real reach: open ? live : 0
            width: open ? 72 + words + 10 : 64
            Behavior on width { Spring { kind: "snappy" } }
            rest: playing ? 0.9 : 0.62
            Behavior on rest { NumberAnimation { duration: 400 } }
            enabled: !center.osd
            opacity: center.osd ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            onClicked: center.shell.mediaRequested()
            Spin { id: turn; speed: song.playing ? 40 : 0; inertia: 1.4 }
            Item {
                x: 34 - song.width / 2
                Rune { name: "rim"; color: song.stroke; light: song.light; strength: 0.4 * song.strength; run: song.run; fade: 1 }
                Rune { name: "disc"; color: song.stroke; strength: song.strength * (1 - 0.7 * song.change); fade: 1; rotation: turn.angle; size: 1 - 0.12 * song.change; visible: song.open }
                Rune { name: "note"; color: song.stroke; strength: song.strength; visible: !song.open; size: 0.62; y: 1; x: 1 }
                Shape { visible: song.open; preferredRendererType: Shape.CurveRenderer
                    ShapePath { fillColor: "transparent"; strokeColor: song.light; strokeWidth: 2; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 0; centerY: 0; radiusX: 27; radiusY: 27; startAngle: -90; sweepAngle: 360 * song.progress } } }
            }
            Item {
                x: 72 - song.width / 2
                opacity: song.open ? (1 - song.change) * Math.max(0, 1 - 1.9 * song.reach) : 0
                transform: Translate { x: 8 * song.reach; y: -6 * song.change }
                RuneText { id: name; centered: false; y: -8; size: 14.5; room: center.textRoom; text: song.shownTitle; color: song.ink }
                RuneText { id: by; centered: false; y: 11.5; size: 10; gap: 2.4; room: center.textRoom; text: song.shownArtist; color: song.stroke }
            }
            // The controls rise where the words were
            Repeater { model: ["next", "", "next"]
                Item { id: key; required property string modelData; required property int index
                    readonly property real inn: Math.max(0, Math.min(1, song.reach * 1.7 - index * 0.25))
                    x: 72 - song.width / 2 + (song.width - 82) * (index + 0.5) / 3; y: 14 * (1 - inn); opacity: inn; visible: inn > 0
                    HoverHandler { id: kh; parent: hit }
                    MouseArea { id: hit; x: -22; y: -38; width: 44; height: 76; cursorShape: Qt.PointingHandCursor; enabled: key.inn > 0.6
                        onClicked: { BarLight.flash(); key.index === 0 ? song.player?.previous() : key.index === 1 ? song.player?.togglePlaying() : song.player?.next(); } }
                    Item { scale: hit.pressed ? 0.85 : kh.hovered ? 1.22 : 1; Behavior on scale { Spring { kind: "pop" } }
                        readonly property color c: kh.hovered ? song.ink : song.stroke
                        Rune { visible: key.modelData !== ""; name: "next"; rotation: key.index === 0 ? 180 : 0; color: parent.c; fade: 1 }
                        Rune { visible: key.index === 1; name: "pause"; color: parent.c; fade: 1; strength: song.playing ? 1 : 0; Behavior on strength { NumberAnimation { duration: 180 } } }
                        Rune { visible: key.index === 1; name: "play"; color: parent.c; fade: 1; strength: song.playing ? 0 : 1; Behavior on strength { NumberAnimation { duration: 180 } } } } } }
        }
        // ---- Volume ----
        Sign {
            id: loud
            width: parent.width; clickable: false
            readonly property real level: center.audio?.volume ?? 0
            readonly property bool muted: center.audio?.muted ?? false
            property real shown: muted ? 0 : level
            Behavior on shown { Spring { kind: "snappy" } }
            onLevelChanged: kindle()
            opacity: center.osd ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Rune { x: 32 - loud.width / 2; name: "horn"; size: 0.85; color: loud.stroke; light: loud.light; run: loud.run; fade: 1; strength: loud.muted ? 0.35 : 1 }
            Repeater { model: 16
                Rune { required property int index; readonly property real lit: Math.max(0, Math.min(1, loud.shown * 16 - index))
                    name: "notch"; fade: 1; x: 66 - loud.width / 2 + index * (loud.width - 128) / 15; size: 0.9 + 1.1 * index / 15 + 0.35 * lit; color: loud.stroke; strength: 0.22 + 0.78 * lit } }
            RuneText { x: loud.width / 2 - 28; text: Math.round(loud.level * 100); size: 19; color: loud.ink; opacity: loud.muted ? 0.4 : 1 }
        }
    }
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    property bool osd: false
    property bool osdMoving: false
    property bool ready: false           // the first values are not a change
    PwObjectTracker { objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }
    Timer { interval: 3000; running: true; onTriggered: center.ready = true }
    Timer { id: over; interval: 1500; onTriggered: { center.osdMoving = true; center.osd = false; still.restart(); } }
    Timer { id: still; interval: 500; onTriggered: center.osdMoving = false }
    function bump() { if (!ready) return; osdMoving = true; osd = true; still.restart(); over.restart(); }
    Connections { target: center.audio; function onVolumeChanged() { center.bump(); } function onMutedChanged() { center.bump(); } }
}
