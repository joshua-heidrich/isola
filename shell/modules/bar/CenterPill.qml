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
import "../../liquid"
import "../../services"
import ".."
import "../quicksettings"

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
    // the stage width eases between the two. (Milk: one goes, then the other comes, and
    // what does not fit the pill any more is not left standing beside it)
    component Turn: Behavior {
        id: turn
        SequentialAnimation {
            PauseAnimation { duration: Theme.milk && turn.targetValue > 0 ? 40 : 0 }
            NumberAnimation { duration: !Theme.milk ? Theme.animBase : turn.targetValue > 0 ? 110 : 55; easing.type: Easing.OutCubic }
        }
    }
    Item {
        id: stage
        clip: Theme.milk && center.osdMoving
        anchors.verticalCenter: parent.verticalCenter
        width: !center.volOsd ? normalRow.implicitWidth : Theme.milk ? tide.width : osdSeg.implicitWidth
        height: normalRow.implicitHeight
        Behavior on width { enabled: center.osdMoving; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

        Row {
            id: normalRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            property real there: center.volOsd ? 0 : 1
            opacity: !Theme.milk ? there : there > 0 ? 1 : 0
            layer.enabled: Theme.milk && there > 0 && there < 1     // (the cover: liquid/codefade.frag)
            layer.effect: CodeFade { strength: normalRow.there; least: 0.5 }
            enabled: !center.volOsd
            Turn on there {}

            Seg {
                id: launchSeg
                implicitWidth: mark.implicitWidth + 32
                LogoMark { id: mark; anchors.centerIn: parent; size: 24; hovered: launchSeg.hovered }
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

        // Milk: the slider of the settings, in the pill: every press of the key moves its edge on
        Loader {
            id: tide
            active: Theme.milk
            anchors.centerIn: parent
            width: 320; height: center.height
            readonly property real there: center.volOsd ? 1 : 0
            property real shown: there
            Turn on shown {}
            opacity: shown
            visible: shown > 0
            sourceComponent: Item {
                Row {
                    anchors.centerIn: parent
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        text: osdSeg.m ? "󰝟" : osdSeg.v < 0.34 ? "󰕿" : osdSeg.v < 0.67 ? "󰖀" : "󰕾"
                        color: osdSeg.m ? Theme.textDim : Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontSize + 5 }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property int glassRole: Plate.Control
                        readonly property real glassFront: osdSeg.m ? 0 : volume.front
                        width: 200; height: 16; radius: 8
                        color: Theme.cardTrack
                        Tide {
                            id: volume
                            property real to: parent.width * Math.min(1, osdSeg.v)
                            width: parent.width; height: parent.height
                            front: to
                            Behavior on to { Spring { kind: "smooth" } }
                            color: osdSeg.m ? Theme.card : Theme.fill
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        }
                    }
                    RollingText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 48
                        text: Math.round(osdSeg.v * 100) + "%"
                        color: osdSeg.m ? Theme.textDim : Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
                    }
                }
            }
        }
        Seg {
            id: osdSeg
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: center.volOsd ? 1 : 0
            // Really gone at rest: transparent and disabled it still swallows
            // the hover of the segments below it
            visible: opacity > 0 && !Theme.milk
            enabled: center.volOsd
            clickable: false
            Turn on opacity {}
            readonly property real v: center.sinkAudio?.volume ?? 0
            readonly property bool m: center.sinkAudio?.muted ?? false
            text: (m ? "󰝟  muted" : "󰕾  " + Math.round(v * 100) + "%")
            fg: m ? Theme.textDim : Theme.accent
        }
    }
}
