// =============================================================================
// Center pill: launcher | clock (calendar) | weather | bell (notification
// center, BellSeg) | media (MediaSeg). Sits in the
// screen center, gives way when an open island on the right needs the room
// (Bar.qml), and morphs into the
// center islands. Keyboard volume changes crossfade the pill's content into
// a short inline volume OSD.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../theme"
import "../../services"
import ".."

GroupPill {
    id: center
    easeWidth: false

    signal launcherRequested()
    signal calendarRequested()
    signal weatherRequested()
    signal mediaRequested()
    signal notificationsRequested()
    readonly property Item cover: mediaSeg.cover       // (Bar.qml, mark)

    // Notification backend for the bell's count and glow
    property var notifStore: null

    // ---- Volume OSD: keyboard volume shows briefly in place of the content ----
    readonly property var sinkAudio: Pipewire.defaultAudioSink?.audio ?? null
    property bool volOsd: false
    property bool volReady: false   // don't show the initial values on bind

    PwObjectTracker { objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }

    Timer { interval: 3000; running: true; onTriggered: center.volReady = true }
    Timer { id: volOsdTimer; interval: 1500; onTriggered: center.setOsd(false) }

    function volumeBump() {
        if (!volReady) return;
        setOsd(true);
        volOsdTimer.restart();
    }
    // Only the crossfade itself eases the stage's width. Otherwise the stage
    // follows its segments directly, which move on their own springs.
    property bool osdMoving: false
    function setOsd(on) {
        osdMoving = true;
        volOsd = on;
        osdMoved.restart();
    }
    Timer { id: osdMoved; interval: Theme.animBase + 40; onTriggered: center.osdMoving = false }

    Connections {
        target: center.sinkAudio
        function onVolumeChanged() { center.volumeBump(); }
        function onMutedChanged() { center.volumeBump(); }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Crossfade stage: the regular segments and the OSD segment stacked,
    // the stage width eases between the two
    Item {
        id: stage
        anchors.verticalCenter: parent.verticalCenter
        width: center.volOsd ? osdSeg.implicitWidth : normalRow.implicitWidth
        height: normalRow.implicitHeight
        Behavior on width { enabled: center.osdMoving; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

        Row {
            id: normalRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            opacity: center.volOsd ? 0 : 1
            enabled: !center.volOsd
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

            Seg {
                id: launchSeg
                implicitWidth: mark.implicitWidth + 32
                LogoMark { id: mark; anchors.centerIn: parent; size: Theme.liquid ? 34 : 24; raised: launchSeg.hovered }
                onClicked: center.launcherRequested()
            }
            Sep {}
            ClockSeg {
                date: clock.date
                onClicked: center.calendarRequested()
            }
            Sep { visible: Settings.weather !== null }
            Seg {
                visible: Settings.weather !== null
                // Without a connection: the last reading, faded, or a blank one
                text: SystemState.weatherText !== "" ? SystemState.weatherText : "󰖐 –°"
                opacity: SystemState.weatherText === "" || SystemState.weatherStale ? 0.45 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                onClicked: center.weatherRequested()
            }
            Sep {}
            BellSeg {
                store: center.notifStore
                onClicked: center.notificationsRequested()
            }
            Sep {}
            MediaSeg { id: mediaSeg; onClicked: center.mediaRequested() }
        }

        Seg {
            id: osdSeg
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: center.volOsd ? 1 : 0
            // Really gone at rest: transparent and disabled it still swallows
            // the hover of the segments below it
            visible: opacity > 0
            enabled: center.volOsd
            clickable: false
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            readonly property real v: center.sinkAudio?.volume ?? 0
            readonly property bool m: center.sinkAudio?.muted ?? false
            text: (m ? "󰝟  muted" : "󰕾  " + Math.round(v * 100) + "%")
            fg: m ? Theme.textDim : Theme.accent
        }
    }
}
