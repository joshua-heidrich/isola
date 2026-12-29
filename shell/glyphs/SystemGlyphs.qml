// Link, Bluetooth and the gear: the way into the quick settings, each to its
// own page.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: sys
    required property var shell          // Bar.qml, takes the requests
    gap: 6; tall: Theme.barHeight
    function part(name) { return ({ net: link, bt: blue })[name] ?? gear; }
    Sign { id: link; width: 56
        readonly property string kind: SystemState.netKind
        readonly property bool wired: kind === "ethernet"
        hue: kind === "none" ? Theme.level(1) : SystemState.netLimited ? Theme.level(0.65) : Theme.accent
        alarm: kind === "none" ? 1 : SystemState.netLimited ? 0.7 : 0
        sat: kind === "none" || SystemState.netLimited ? 1.1 : 0.95
        onClicked: sys.shell.settingsRequested("net")
        property real beat: 0
        NumberAnimation on beat { running: link.live > 0.01; from: 0; to: 5; duration: 1400; loops: Animation.Infinite; onStopped: link.beat = 0 }
        Mark { visible: link.wired; name: "net"; dy: 5; size: 0.86; foot: 0.35 }
        Item { visible: !link.wired
            Repeater { model: 4
                Mark { required property int index; name: "wave" + index; size: 0.82; dy: 8; foot: 0.5
                    strength: link.kind === "none" ? 0.2 : Math.min(1, link.rest + link.live * Math.max(0, 1 - Math.abs(link.beat - index - 0.5))) } }
            Mark { visible: link.kind === "none"; name: "slash"; size: 0.82; dy: 5; foot: 0.8 } }
    }
    Fold { id: blue; on: SystemState.btOn; gap: 6; tall: Theme.barHeight
        Sign { id: bt; width: 42; rest: SystemState.btConnected > 0 ? 0.95 : 0.7; sat: SystemState.btConnected > 0 ? 1.1 : 0.95; onClicked: sys.shell.settingsRequested("bt")
            Mark { name: "blue"; dy: 5; size: 0.86; foot: 0.35 } } }
    Sign { id: gear; width: 58; sat: 0.95; onClicked: sys.shell.settingsRequested("")
        Spin { id: spin; speed: gear.hovered ? 60 : SystemState.systemBusy ? 22 : 0; inertia: 0.9 }
        Mark { name: "geared"; dx: -19; dy: -13; size: 0.9; rotation: -spin.angle * 8 / 7 + 8; depth: 0.4; foot: 0.8 }
        Mark { name: "gear"; dx: 4; dy: 7; size: 0.92; rotation: spin.angle; foot: 0.5 } }
}
