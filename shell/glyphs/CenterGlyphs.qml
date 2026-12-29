// Launcher, time, date, weather, notifications, music. The volume takes the
// place of the song for a moment while a key changes it.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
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
    gap: 8; tall: Theme.barHeight
    function part(name) { return ({ launcher: mark, calendar: leaf, weather: sky, notifications: bell, media: music })[name] ?? null; }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var sun: Sun.now(clock.date, Settings.weather)

    Sign { id: mark; width: 62; onClicked: center.shell.launcherRequested()
        Mark { name: "isola"; dy: 5; size: 0.9; foot: 0.4 } }

    // ---- Time: the dial behind the figures, its hands where they belong ----
    Sign {
        id: time
        width: 84
        onClicked: center.shell.calendarRequested()
        // Whole turns since midnight, so a hand never runs back
        property real minutes: clock.date.getHours() * 60 + clock.date.getMinutes()
        Behavior on minutes { NumberAnimation { duration: 700; easing.type: Easing.OutBack } }
        Mark { name: "dial"; foot: 0.1 }
        // A hand behind the figures steps back
        component Hand: Rectangle { property real angle; property real long
            x: -width / 2; y: -long; height: long + width / 2; radius: width / 2; antialiasing: true; color: time.light; opacity: 0.62 + 0.36 * Math.cos(angle * Math.PI / 180)
            id: h; transform: Rotation { origin.x: h.width / 2; origin.y: h.long; angle: h.angle } }
        Item { x: 2.2 * time.px; y: time.head + 1.4 * time.py - 1.5 * time.live
            // The hour so far, as a slice
            Shape { opacity: 0.34 + 0.2 * time.live; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; startX: 0; startY: 0
                    fillGradient: LinearGradient { x1: 0; x2: 0; y1: -29; y2: 29; GradientStop { position: 0; color: time.tone } GradientStop { position: 1; color: Tones.alpha(time.tone, 0.1) } }
                    PathAngleArc { moveToStart: false; centerX: 0; centerY: 0; radiusX: 29; radiusY: 29; startAngle: -90; sweepAngle: 6 * (time.minutes % 60) } PathLine { x: 0; y: 0 } } }
            Glyph { name: "marks"; color: time.light; strength: 0.4 + 0.5 * time.live; foot: 0 }
            Hand { width: 5; long: 14; angle: 0.5 * time.minutes }
            Hand { width: 3.6; long: 22; angle: 6 * time.minutes } }
        Figure { y: time.base - 1; text: Qt.formatDateTime(clock.date, "HH:mm"); size: 29; color: time.ink }
    }

    // ---- Date: a sheet of the calendar, the weekday in its head ----
    Sign {
        id: leaf
        width: 58
        onClicked: center.shell.calendarRequested()
        Mark { name: "sheet"; foot: 0.12; dy: 3 }
        Figure { x: 2.2 * leaf.px; y: leaf.head - 12 + 1.4 * leaf.py - 1.5 * leaf.live; text: clock.date.toLocaleDateString(Qt.locale(), "ddd").replace(".", "").toUpperCase(); size: 11; color: Theme.lightBase ? "white" : leaf.t.deep }
        Figure { y: leaf.base - 1; text: clock.date.getDate(); size: 25; color: leaf.ink }
    }

    // ---- Weather ----
    Fold {
        id: sky
        on: Settings.weather !== null
        gap: 8; tall: Theme.barHeight
        Sign {
            id: air
            width: 68
            readonly property string kind: SystemState.weatherSky
            readonly property bool clear: kind === "sunny"
            readonly property bool day: center.sun.day
            readonly property color gold: Theme.lightBase ? "#c98200" : day ? "#ffcf6b" : "#dbe4ff"
            opacity: SystemState.weatherText === "" || SystemState.weatherStale ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            onClicked: center.shell.weatherRequested()
            property real fall: 0
            NumberAnimation on fall { running: air.live > 0.01; from: 0; to: 1; duration: 1400; loops: Animation.Infinite }
            Mark { visible: air.clear || air.kind === "partly"; name: air.day ? "sun" : "moon"; color: air.gold; light: "white"; depth: 0.4; foot: 0.4
                dx: air.clear ? 0 : 13; dy: air.clear ? 1 : -7; size: air.clear ? 1 : 0.78; rotation: air.day ? 45 * air.live : -10 * air.live }
            Mark { visible: air.kind === "fog"; name: "mist"; dx: 5 * Math.sin(6.283 * air.fall) * air.live; foot: 0.3 }
            Mark { visible: !air.clear && air.kind !== "fog"; name: "cloud"; dy: air.kind === "partly" ? 3 : -3; foot: 0.1 }
            Mark { visible: air.kind === "storm"; name: "bolt"; dx: 21; dy: 13; color: Theme.level(0.35); foot: 1; id: bolt
                SequentialAnimation on opacity { running: air.live > 0.3; loops: Animation.Infinite; onStopped: bolt.opacity = 1; NumberAnimation { to: 0.2; duration: 60 } NumberAnimation { to: 1; duration: 50 } NumberAnimation { to: 0.4; duration: 90 } NumberAnimation { to: 1; duration: 60 } PauseAnimation { duration: 1000 } } }
            // Rain and snow fall on both sides of the number
            Repeater {
                model: ["rain", "pour", "storm", "snow"].includes(air.kind) ? (air.kind === "pour" ? 10 : 6) : 0
                Glyph { required property int index
                    readonly property bool snow: air.kind === "snow"
                    readonly property int side: index % 2 ? 1 : -1
                    readonly property real p: ((index * 0.618) % 1 + air.fall) % 1
                    visible: !(air.kind === "storm" && side > 0)
                    name: snow ? "flake" : "drop"; size: 1.1; foot: 1; color: air.light
                    x: side * (20 + 5 * ((index >> 1) % 3)) - (snow ? 2 * Math.sin(6.28 * p) : 4 * p); y: 10 + 20 * p
                    strength: Math.sin(Math.PI * Math.min(1, 0.15 + p * 0.85)) } }
            Figure { y: air.base; x: 2; text: SystemState.weatherTemp; size: text.length > 3 ? 20 : 22; color: air.ink }
        }
    }

    // ---- Notifications ----
    Sign {
        id: bell
        width: 58
        readonly property int count: center.notifStore?.count ?? 0
        readonly property bool quiet: center.notifStore?.dnd ?? false
        readonly property bool fresh: (center.notifStore?.unseen ?? 0) > 0 && !quiet
        rest: fresh ? 0.95 : quiet ? 0.45 : 0.74
        sat: fresh ? 1.1 : 0.95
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
        readonly property bool bare: count === 0 || quiet
        Item { y: -28; rotation: bell.lag; Mark { dy: bell.bare ? 32 : 29; size: 0.92; name: "clapper"; foot: 0.6 } }
        Item { y: -28; rotation: bell.swing; Mark { dy: bell.bare ? 32 : 29; size: 0.92; name: "bell"; foot: bell.bare ? 0.4 : 0.14 } }
        Mark { name: "slash"; dy: 5; foot: 0.9; strength: bell.quiet ? 0.9 : 0; Behavior on strength { NumberAnimation { duration: 260 } } }
        Figure { visible: !bell.bare; y: bell.base - 1; text: bell.count; color: bell.ink }
    }

    // ---- Music: the cover, large, and gone towards the words on it ----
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
            readonly property string cover: player?.trackArtUrl ?? ""
            readonly property real words: Math.max(118, name.length, by.length)
            readonly property real reach: open ? live : 0
            readonly property bool pictured: open && art.status === Image.Ready
            width: open ? 56 + words + 14 : 60
            Behavior on width { Spring { kind: "snappy" } }
            rest: playing ? 0.9 : 0.62
            Behavior on rest { NumberAnimation { duration: 400 } }
            enabled: !center.osd
            opacity: center.osd ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            onClicked: center.shell.mediaRequested()
            Item {
                x: -song.width / 2; y: -34 + 1.4 * song.py
                width: 132; height: 68
                visible: song.pictured
                opacity: song.strength * (1 - 0.8 * song.change) * (1 - 0.35 * song.reach)
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: haze; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                ClippingRectangle { width: parent.width; height: parent.height; radius: 16; color: "transparent"
                    Image { id: art; width: parent.width; height: 132; y: -28 - 5 * song.live + 6 * song.change; source: song.cover; sourceSize: Qt.size(264, 264); fillMode: Image.PreserveAspectCrop; asynchronous: true; scale: 1 + 0.05 * song.live } }
            }
            Item { id: haze; visible: false; layer.enabled: true; width: 132; height: 68
                Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "white" } GradientStop { position: 0.30; color: "#e0ffffff" } GradientStop { position: 0.62; color: "#50ffffff" } GradientStop { position: 1; color: "transparent" } } } }
            Item { x: 30 - song.width / 2; visible: !song.pictured; Mark { name: "note"; size: 0.86; dy: 5; foot: 0.35 } }
            Item {
                x: 56 - song.width / 2
                opacity: song.open ? (1 - song.change) * Math.max(0, 1 - 1.9 * song.reach) : 0
                transform: Translate { x: 8 * song.reach; y: -6 * song.change }
                Figure { id: name; centered: false; y: -9; size: 19; room: center.textRoom; text: song.shownTitle; color: song.ink }
                Figure { id: by; centered: false; y: 12; size: 15; weight: Font.Medium; room: center.textRoom; text: song.shownArtist; color: song.t.sub }
            }
            // How far it has come
            Rectangle { visible: song.open; x: 56 - song.width / 2; y: 27; width: song.width - 70; height: 3; radius: 1.5; color: Tones.alpha(song.tone, 0.22)
                Rectangle { height: 3; radius: 1.5; width: Math.max(3, parent.width * song.progress); color: song.light; Behavior on width { NumberAnimation { duration: 900 } } } }
            // The controls rise where the words were
            Repeater { model: ["prev", "pause", "next"]
                Item { id: key; required property string modelData; required property int index
                    readonly property real inn: Math.max(0, Math.min(1, song.reach * 1.7 - index * 0.25))
                    x: 56 - song.width / 2 + (song.width - 70) * (index + 0.5) / 3; y: -2 + 14 * (1 - inn); opacity: inn; visible: inn > 0
                    HoverHandler { id: kh; parent: hit }
                    MouseArea { id: hit; x: -22; y: -36; width: 44; height: 76; cursorShape: Qt.PointingHandCursor; enabled: key.inn > 0.6
                        onClicked: { BarLight.flash(); key.index === 0 ? song.player?.previous() : key.index === 1 ? song.player?.togglePlaying() : song.player?.next(); } }
                    Item { scale: hit.pressed ? 0.85 : kh.hovered ? 1.15 : 1; Behavior on scale { Spring { kind: "pop" } }
                        readonly property color c: kh.hovered ? song.ink : song.light
                        Glyph { visible: key.index !== 1; name: key.modelData; color: parent.c; foot: 0.7 }
                        Repeater { model: key.index === 1 ? ["pause", "play"] : []
                            Glyph { required property string modelData; name: modelData; color: parent.c; foot: 0.75; size: 0.68; strength: song.playing === (modelData === "pause") ? 1 : 0; Behavior on strength { NumberAnimation { duration: 180 } } } } } } }
        }
        // ---- Volume: bars that grow to the right, the horn behind them ----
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
            Mark { dx: 36 - loud.width / 2; dy: 5; name: "horn"; foot: 0.35; strength: loud.muted ? 0.35 : 0.9 }
            Repeater { model: 14
                Rectangle { required property int index; readonly property real lit: Math.max(0, Math.min(1, loud.shown * 14 - index))
                    x: 48 - loud.width / 2 + index * (loud.width - 122) / 13; width: 5; height: 8 + 30 * Math.pow(index / 13, 1.5) + 4 * lit; y: 20 - height; radius: 2.5
                    color: Tones.alpha(lit > 0 ? loud.light : loud.tone, 0.24 + 0.76 * lit) } }
            Figure { x: loud.width / 2 - 30; y: 2; text: Math.round(loud.level * 100); size: 25; color: loud.ink; opacity: loud.muted ? 0.4 : 1 }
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
