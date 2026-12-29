// Capture: hold still, and look at the birdie.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property bool recording: false
    property bool pending: false
    property string clock: ""
    width: recording ? 76 + txt.implicitWidth : 62
    Behavior on width { Spring { kind: "snappy" } }
    paint: recording || pending ? "#d61f3c" : "#1f8fb0"; bx: 31; by: 24
    property real pop: 0
    property real flash: 0
    onLiveChanged: if (live > 0.2 && !bird.running) bird.start()
    SequentialAnimation { id: bird
        NumberAnimation { target: tile; property: "pop"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 3 }
        PauseAnimation { duration: 260 }
        NumberAnimation { target: tile; property: "flash"; to: 1; duration: 50 } NumberAnimation { target: tile; property: "flash"; to: 0; duration: 620; easing.type: Easing.OutCubic }
        NumberAnimation { target: tile; property: "pop"; to: 0; duration: 260; easing.type: Easing.InBack }
        PauseAnimation { duration: 700 } }
    SequentialAnimation on opacity { running: tile.pending; loops: Animation.Infinite; alwaysRunToEnd: true; NumberAnimation { to: 0.55; duration: 400 } NumberAnimation { to: 1; duration: 400 } }
    Layer { depth: 0.4
        // Three legs, and shoes on them
        Vec { d: "M31 38L20 52M31 38V52M31 38L42 52"; line: "#c98d4a"; w: 2.4 }
        // The one behind the camera
        Vec { d: "M12 30C10 14 20 8 27 10C34 8 42 14 41 30L44 46H8Z"; a: "#3c3252"; b: "#17101f"; y0: 9; y1: 46 } Vec { d: "M15 22Q13 34 12 45M22 14Q19 30 19 45"; line: "#30ffffff"; w: 1 } }
    Layer { depth: 0.8
        Item { x: 31; y: 27; scale: 1 + 0.03 * tile.pop
            Rectangle { x: -15; y: -13; width: 30; height: 25; radius: 3; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#c9803c" } GradientStop { position: 1; color: "#6f3a14" } } border { width: 1; color: "#3f1e08" } }
            Rectangle { x: -15; y: -13; width: 30; height: 3; radius: 1.5; color: M.brass.lit } Rectangle { x: -15; y: 9.4; width: 30; height: 2.6; radius: 1.3; color: M.brass.mid }
            Rectangle { x: -10.4; y: -11; width: 20.8; height: 20.8; radius: 10.4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.brass.hi } GradientStop { position: 1; color: M.brass.lo } } }
            Rectangle { x: -7.6; y: -8.2; width: 15.2; height: 15.2; radius: 7.6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#10182e" } GradientStop { position: 1; color: tile.recording ? "#c0203a" : "#3a6ab0" } } } Vec { d: "M-4.6 -2.6Q-3.4 -5.6 -0.4 -6"; line: "#c0ffffff"; w: 1.6 }
            // The birdie, on its spring
            Item { visible: tile.pop > 0.02; x: 0; y: 0
                Vec { readonly property real l: 13 * tile.pop; d: "M0 0L" + 0.25 * l + " " + -3 + "L" + 0.4 * l + " " + 3 + "L" + 0.6 * l + " " + -3 + "L" + 0.8 * l + " " + 3 + "L" + l + " -1"; line: "#e8e8f0"; w: 1.6 }
                Item { x: 15 * tile.pop; y: -2; scale: tile.pop; rotation: 8 * Math.sin(tile.time * 18) * tile.pop
                    Rectangle { x: -6; y: -7; width: 13; height: 13; radius: 6.5; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff08a" } GradientStop { position: 1; color: "#f0b01e" } } } Vec { d: "M6 -2L12 0L6 2.4Z"; a: M.orange } Rectangle { x: 1.6; y: -4.4; width: 3; height: 3.4; radius: 1.5; color: "#20120a" } Vec { d: "M-5 1Q-1 5 1 0"; line: "#c88a10"; w: 1.3 } Vec { d: "M-1 -7L-3 -11M0.6 -7L1 -11.6"; line: "#f0b01e"; w: 1.5 } } } }
        // Flash pan in his hand
        Vec { d: "M50 40V15"; line: "#6a5a7a"; w: 2 } Rectangle { x: 46; y: 34; width: 8; height: 7; radius: 3.5; color: "#ffd9b8"; antialiasing: true } Rectangle { x: 43; y: 11.6; width: 14; height: 4.4; radius: 1.6; color: "#aab0c0"; antialiasing: true }
        Glow { x: 50; y: 12; r: 60; color: "white"; core: tile.flash } Vec { x: 50; y: 11; rotation: 20; scale: 0.4 + 0.8 * tile.flash; opacity: tile.flash; d: M.star(16, 0.4, 9); a: "white" } }
    Rectangle { width: tile.width; height: 52; color: "white"; opacity: 0.75 * Math.max(0, 2 * tile.flash - 1) }
    Layer { depth: 0.9; visible: tile.recording
        Rectangle { x: 41; y: 17; width: 7; height: 7; radius: 3.5; color: "#ff3a4a"; antialiasing: true; border { width: 1.4; color: "white" } }
        Rectangle { x: 31 - width / 2; y: 26 - height / 2; width: 14 * tile.live; height: width; radius: 2.5; color: "white" } }
    Layer { depth: 0.9; Text { id: txt; x: 65; height: 52; verticalAlignment: Text.AlignVCenter; opacity: tile.recording ? 1 : 0; text: tile.clock; color: "white"; style: Text.Outline; styleColor: "#5a0818"; font { family: "Lilita One"; pixelSize: 21 } } }
}
