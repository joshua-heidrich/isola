// A workspace: a world of its own. The active one is in full light with its
// orbit around it; an app lives on a station.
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
    width: active ? 66 : 46
    Behavior on width { Spring { kind: "pop" } }
    property real on: active ? 1 : 0
    Behavior on on { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    skyTop: M.mix("#0a1019", "#10233c", on); skyBottom: M.mix("#111b27", "#1d4166", on)
    property real go: 0
    NumberAnimation on go { running: tile.live > 0.01; from: 0; to: 6.283; duration: 5200; loops: Animation.Infinite }
    readonly property real cx: width / 2
    component Orbit: Vec { property bool front; x: tile.cx; y: 26; rotation: -14; opacity: tile.on
        d: front ? "M-28 0A28 8 0 0 0 28 0" : "M-28 0A28 8 0 0 1 28 0"; line: M.beam.lit; w: 1.3 }
    Layer { depth: -0.7; Stars { anchors.fill: parent; count: 9 } }
    Layer { depth: 0.1; Orbit { front: false } }
    Layer { depth: 0.5; opacity: 0.62 + 0.38 * tile.on
        Ball { x: tile.cx; y: 26; r: 15.5 + 2 * tile.on; kind: tile.app ? (tile.ai ? 7 : 5) : tile.number - 1; turn: tile.go; air: true } }
    Layer { depth: 0.8
        Orbit { front: true }
        Rectangle { readonly property real u: tile.go + 0.6; x: tile.cx + 28 * Math.cos(u) - 2; y: 26 + 8 * Math.sin(u) - 7 * Math.cos(u) - 2; width: 4; height: 4; radius: 2; color: "white"; opacity: tile.on } }
    Layer { depth: 1
        Fig { visible: !tile.app; x: tile.cx; y: 26; text: tile.number; size: 18 + 2 * tile.on }
        Vec { visible: tile.ai; x: tile.cx; y: 26; rotation: 90 * tile.live; d: "M0 -11Q1.8 -1.8 11 0Q1.8 1.8 0 11Q-1.8 1.8 -11 0Q-1.8 -1.8 0 -11Z"; a: "#ffffff"; b: "#dcecff"; y0: -11; y1: 11 }
        Text { visible: tile.icon !== ""; x: tile.cx - width / 2; y: 26 - height / 2; text: tile.icon; color: "white"; style: Text.Outline; styleColor: "#9003080e"; font { family: "JetBrainsMono Nerd Font"; pixelSize: 22 } } }
}
