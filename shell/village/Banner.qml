// A workspace: a pennant with its number. The active one is dyed in the colour
// of the wallpaper, the others are plain cloth. An app has its sign on a shield.
import QtQuick
import "../theme"
import "../tiles"
import "Mat.js" as M
Tile {
    id: tile
    property int number: 1
    property string icon: ""
    property bool ai: false
    property bool active: false
    readonly property bool app: icon !== "" || ai
    width: active ? 58 : 46
    Behavior on width { Spring { kind: "pop" } }
    property real on: active ? 1 : 0
    Behavior on on { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
    readonly property color dye: app ? hue : Theme.palette.accent
    skyTop: M.mix("#4a2d16", "#6b4423", on); skyBottom: M.wood.deep
    property real sway: 0
    NumberAnimation on sway { running: tile.live > 0.01; from: 0; to: 6.283; duration: 1700; loops: Animation.Infinite; onStopped: tile.sway = 0 }
    readonly property real mid: width / 2
    readonly property real r: 14.5 + 3.5 * on
    Layer { depth: -0.5; Glow { x: tile.mid; y: 20; r: 34; color: M.gold.lit; core: 0.10 + 0.32 * tile.on } }
    Layer { depth: 0.6; visible: !tile.app
        Vec { x: tile.mid; readonly property real s: 1.8 * Math.sin(tile.sway) * tile.live; readonly property real r: tile.r
            readonly property real foot: 41 + 4 * tile.on
            d: "M" + -r + " 6H" + r + "C" + r + " 18 " + (r + s) + " 26 " + (r + s) + " " + foot + "L" + 1.5 * s + " " + (foot - 7) + "L" + (-r + s) + " " + foot + "C" + (-r + s) + " 26 " + -r + " 18 " + -r + " 6Z"
            a: M.mix("#c9b087", Qt.lighter(tile.dye, 1.08), tile.on); b: M.mix("#7d6442", Qt.darker(tile.dye, 1.75), tile.on); y0: 6; y1: 44 }
        Rectangle { x: tile.mid - tile.r - 3; y: 5; width: 2 * tile.r + 6; height: 3; radius: 1.5; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 1; color: M.gold.lo } } }
        Fig { x: tile.mid; y: 22.5; text: M.roman[tile.number] ?? tile.number; size: tile.number === 8 ? 13 : tile.number > 3 && tile.number !== 5 ? 16 : 18; color: M.mix(M.page.ink, "#fff8e4", tile.on); shade: M.alpha("#000000", 0.45 * tile.on) } }
    Layer { depth: 0.6; visible: tile.app
        Item { x: tile.mid; y: 26; scale: 0.94 + 0.06 * tile.on
            Rectangle { x: -19; y: -19; width: 38; height: 38; radius: 19; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.gold.hi } GradientStop { position: 0.5; color: M.gold.mid } GradientStop { position: 1; color: M.gold.lo } } }
            Rectangle { x: -16.4; y: -16.4; width: 32.8; height: 32.8; radius: 16.4; antialiasing: true; gradient: Gradient { GradientStop { position: 0; color: M.mix("#6e4a28", Qt.lighter(tile.dye, 1.05), tile.on) } GradientStop { position: 1; color: M.mix("#38200e", Qt.darker(tile.dye, 1.8), tile.on) } } }
            Vec { visible: tile.ai; d: "M0 -12Q2 -2 12 0Q2 2 0 12Q-2 2 -12 0Q-2 -2 0 -12Z"; a: M.mix(M.gold.hi, "#fffdf2", tile.on); b: M.mix(M.gold.lit, "#fff3cf", tile.on); y0: -12; y1: 12; rotation: 90 * tile.live }
            Text { visible: !tile.ai; x: -width / 2; y: -height / 2; text: tile.icon; color: M.mix(M.gold.lit, "#fff8e4", tile.on); font { family: "JetBrainsMono Nerd Font"; pixelSize: 23 } } } }
}
