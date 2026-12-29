// Launcher, time, date, weather, notifications, music. The volume takes the
// place of the song for a moment while a key changes it.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../theme"
import "../services"
import "Sun.js" as Sun
TileGroup {
    id: center
    required property var shell          // Bar.qml, takes the requests
    property var notifStore: null
    property real textRoom: 178
    function part(name) { return ({ launcher: mark, calendar: leaf, weather: sky, notifications: bell, media: music })[name] ?? null; }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    IsolaTile { id: mark; onClicked: center.shell.launcherRequested() }
    ClockTile { date: clock.date; onClicked: center.shell.calendarRequested() }
    DateTile { id: leaf; date: clock.date; onClicked: center.shell.calendarRequested() }
    Fold {
        id: sky
        on: Settings.weather !== null
        WeatherTile {
            // Without a connection: the last reading, faded, or a blank one
            readonly property var read: SystemState.weatherText.split(" ")
            sky: ({ "󰖙": "sunny", "󰖕": "partly", "󰖐": "cloud", "󰖑": "fog", "󰖗": "rain", "󰖘": "snow", "󰖖": "pour", "󰖓": "storm" })[read[0]] ?? "cloud"
            temp: read[1] ?? "–"
            day: Sun.now(clock.date, Settings.weather).day
            opacity: SystemState.weatherText === "" || SystemState.weatherStale ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animBase } }
            onClicked: center.shell.weatherRequested()
        }
    }
    BellTile {
        id: bell
        count: center.notifStore?.count ?? 0
        quiet: center.notifStore?.dnd ?? false
        fresh: (center.notifStore?.unseen ?? 0) > 0 && !quiet
        sat: fresh ? 1 : 0.6
        onClicked: center.shell.notificationsRequested()
        Connections { target: center.notifStore; ignoreUnknownSignals: true; function onArrived() { if (!bell.quiet) bell.ring(); } }
    }
    Item {
        id: music
        height: 52
        width: center.osd ? Math.max(210, song.width) : song.width
        Behavior on width { enabled: center.osdMoving; Spring { kind: "smooth" } }
        SongTile {
            id: song
            readonly property var player: SystemState.player
            textRoom: center.textRoom
            title: SystemState.playerTitle
            artist: player?.trackArtist ?? ""
            cover: player?.trackArtUrl ?? ""
            playing: SystemState.playerPlaying && title !== ""
            onClicked: center.shell.mediaRequested()
            onPrevious: player?.previous()
            onToggled: player?.togglePlaying()
            onNext: player?.next()
            enabled: !center.osd
            opacity: center.osd ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 180 } }
            // MPRIS has no position signal, so it is read once a second
            Timer { interval: 1000; running: song.playing; repeat: true; triggeredOnStart: true
                onTriggered: { const p = song.player; song.progress = p && p.length > 0 ? Math.max(0, Math.min(1, p.position / p.length)) : 0; } }
        }
        VolumeTile {
            width: parent.width
            level: center.audio?.volume ?? 0
            muted: center.audio?.muted ?? false
            opacity: center.osd ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }
    }

    // ---- Volume ----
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
