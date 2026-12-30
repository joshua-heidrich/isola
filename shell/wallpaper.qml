// =============================================================================
// Live wallpaper: plays the video named in the state file wallpaper-live in an
// endless loop, above the still picture that awww shows. An instance of its
// own (live-wallpaper.service), so decoding never gets in the shell's way, and
// with a still wallpaper it does not run at all.
//
// The still is the first frame, so fading in and out is invisible. It pauses
// where nobody would see it move: behind a fullscreen window or a sheet of milk
// glass, on the lock screen, and on battery. When the state file empties it fades out and quits.
//
// Small videos are pixel art and keep their hard edges.
// =============================================================================
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import "./theme"

ShellRoot {
    id: root

    property string path: ""
    property bool leaving: false
    property bool locked: false
    property bool covered: false

    FileView {
        path: Theme.stateDir + "/wallpaper-live"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const p = text().trim();
            root.leaving = p === "";
            if (p !== "") root.path = p;
        }
        onLoadFailed: root.leaving = true
    }
    Timer { running: root.leaving; interval: 900; onTriggered: Qt.quit() }

    // Written by scripts/lock-screen.sh
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-lock.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.locked = text().trim() === "locked"
        onLoadFailed: root.locked = false
    }

    // Written by shell.qml
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-sheet.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.covered = text().trim() === "covered"
        onLoadFailed: root.covered = false
    }

    Variants {
        id: windows
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "live-wallpaper"
            mask: Region {}
            color: "transparent"

            readonly property var monitor: Hyprland.monitorFor(modelData)
            readonly property bool unseen: root.locked || root.covered || UPower.onBattery
                || (monitor?.activeWorkspace?.hasFullscreen ?? false)

            readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
            MediaPlayer {
                id: player
                source: root.path !== "" ? "file://" + root.path : ""
                loops: MediaPlayer.Infinite
                videoOutput: video
                onSourceChanged: win.follow()
                onErrorOccurred: (error, message) => console.warn("live wallpaper:", message)
            }
            function follow() {
                if (root.path === "") return;
                if (unseen) player.pause(); else player.play();
            }
            onUnseenChanged: follow()
            Component.onCompleted: follow()

            Item {
                id: stage
                anchors.fill: parent
                clip: true
                opacity: video.started && !root.leaving ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 800; easing.type: Easing.InOutQuad } }

                readonly property size frame: video.sourceRect.width > 0
                    ? Qt.size(video.sourceRect.width, video.sourceRect.height) : Qt.size(16, 9)
                readonly property bool pixels: frame.width > 16 && frame.width <= 960
                // Fills the screen, what is too much is cut off evenly
                readonly property real zoom: Math.max(width / frame.width, height / frame.height)

                VideoOutput {
                    id: video
                    property bool started: false
                    anchors.centerIn: parent
                    width: stage.frame.width * stage.zoom
                    height: stage.frame.height * stage.zoom
                    fillMode: VideoOutput.Stretch
                    layer.enabled: stage.pixels
                    layer.smooth: false
                    layer.textureSize: Qt.size(stage.frame.width, stage.frame.height)
                    Connections {
                        target: video.videoSink
                        function onVideoFrameChanged() { video.started = true; }
                    }
                }
            }
        }
    }

    // qs -p <this> ipc call livewallpaper state
    IpcHandler {
        target: "livewallpaper"
        function state(): string {
            return JSON.stringify({ path: root.path, locked: root.locked, battery: UPower.onBattery,
                                    playing: windows.instances.map(w => w.playing) });
        }
    }
}
