// The volume: the high striker. Who turns it all the way up rings the bell.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Booth {
    id: tile
    property real level: 0
    property bool muted: false
    property real shown: muted ? 0 : level
    Behavior on shown { Spring { kind: "pop" } }
    property real blow: 0                // 0 up .. 1 down
    onLevelChanged: strike.restart()
    onMutedChanged: strike.restart()
    SequentialAnimation { id: strike
        NumberAnimation { target: tile; property: "blow"; to: 1; duration: 70; easing.type: Easing.InQuad } NumberAnimation { target: tile; property: "blow"; to: 0; duration: 420; easing.type: Easing.OutBack } }
    clickable: false; paint: "#c81f3a"; bx: width - 82; by: 26
    readonly property real x0: 58
    readonly property real x1: width - 76
    readonly property bool peak: level >= 0.995 && !muted
    Layer { depth: 0.3
        Rectangle { x: tile.x0 - 6; y: 15; width: tile.x1 - tile.x0 + 14; height: 23; radius: 6; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff2d6" } GradientStop { position: 1; color: "#d9b886" } } border { width: 1; color: "#7a4410" } }
        Repeater { model: 21; Rectangle { required property int index; x: tile.x0 + index * (tile.x1 - tile.x0) / 20 - 0.8; y: 18; width: 1.6; height: index % 5 ? 4 : 7; color: M.mix("#2f9e5a", M.red, index / 20) } }
        Rectangle { x: tile.x0; y: 28; width: tile.x1 - tile.x0; height: 5; radius: 2.5; color: "#5a3414"; antialiasing: true }
        Rectangle { x: tile.x0; y: 28; width: Math.max(5, (tile.x1 - tile.x0) * Math.max(0, Math.min(1, tile.shown))); height: 5; radius: 2.5; antialiasing: true; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ffd84d" } GradientStop { position: 1; color: "#ff4a3a" } } }
        // Puck
        Item { x: tile.x0 + (tile.x1 - tile.x0) * Math.max(0, Math.min(1.02, tile.shown)); y: 30.5; Rectangle { x: -6; y: -8; width: 12; height: 16; radius: 4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ff7a7a" } GradientStop { position: 1; color: "#a01030" } } border { width: 1; color: "#5a0818" } } Vec { d: M.star(3.8, 0.45); a: "white" } }
        // Bell
        Item { x: tile.x1 + 15; y: 26; rotation: tile.peak ? 14 * Math.sin(tile.blow * 20) : 0; scale: 1 + (tile.peak ? 0.2 * tile.blow : 0); Rectangle { x: -9; y: -9; width: 18; height: 18; radius: 9; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#fff3b8" } GradientStop { position: 1; color: "#c8801e" } } border { width: 1; color: "#7a4410" } } Rectangle { x: -2.4; y: -2.4; width: 4.8; height: 4.8; radius: 2.4; color: "#8a5212" } Repeater { model: 8; Vec { required property int index; rotation: index * 45; d: "M12 0H18"; line: "#fff6c8"; w: 2; opacity: tile.peak ? tile.blow : 0 } } } }
    // The hammer
    Layer { depth: 0.7
        Rectangle { x: 38; y: 38; width: 22; height: 7; radius: 3; color: "#3a2a5a"; antialiasing: true } Rectangle { x: 41; y: 35.4 + 2 * tile.blow; width: 16; height: 5; radius: 2.5; color: M.gold; antialiasing: true }
        Item { x: 14; y: 44; rotation: -34 + 40 * tile.blow; Rectangle { x: 0; y: -2.4; width: 32; height: 4.8; radius: 2.4; color: "#c98d4a"; antialiasing: true } Rectangle { x: 26; y: -11; width: 15; height: 21; radius: 4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: "#ff8a5a" } GradientStop { position: 1; color: "#a8302a" } } border { width: 1; color: "#5a1410" } } Rectangle { x: 26; y: -4; width: 15; height: 3; color: M.gold } Rectangle { x: -4; y: -5; width: 11; height: 10; radius: 5; color: "white"; antialiasing: true; border { width: 0.8; color: "#b8a8b0" } } } }
    Fig { x: tile.width - 28; y: 26; text: Math.round(tile.level * 100); size: 24; opacity: tile.muted ? 0.4 : 1 }
    Vec { visible: tile.muted; d: "M" + (tile.width - 48) + " 38L" + (tile.width - 9) + " 14"; line: "white"; w: 3.4 }
}
