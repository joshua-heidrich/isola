// Link, Bluetooth and the wheel: the way into the quick settings, each to its
// own page.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: sys
    required property var shell          // Bar.qml, takes the requests
    gap: 2; tall: Theme.barHeight
    function part(name) { return ({ net: link, bt: blue })[name] ?? wheel; }
    Sign { id: link; width: 58
        readonly property string kind: SystemState.netKind
        readonly property bool wired: kind === "ethernet"
        hue: kind === "none" ? Theme.level(1) : SystemState.netLimited ? Theme.level(0.65) : Theme.accent
        alarm: kind === "none" ? 1 : SystemState.netLimited ? 0.7 : 0
        rest: 0.8; sat: kind === "none" || SystemState.netLimited ? 1.1 : 0.6
        onClicked: sys.shell.settingsRequested("net")
        property real beat: 0
        NumberAnimation on beat { running: link.live > 0.01; from: 0; to: 4; duration: 1500; loops: Animation.Infinite; onStopped: link.beat = 0 }
        Rune { visible: link.wired; name: "tree"; size: 0.9; color: link.stroke; light: link.light; strength: link.strength; run: link.run }
        Item { visible: !link.wired; y: 1
            Rune { name: "gem"; y: 17; size: 0.8; color: link.stroke; fade: 1; strength: link.strength }
            Repeater { model: 3
                Rune { required property int index; name: "wave" + index; size: 0.9; color: link.stroke; light: link.light; run: link.run; fade: 0.8
                    strength: link.kind === "none" ? 0.25 : Math.min(1, link.rest * 0.9 + link.live * Math.max(0, 1 - Math.abs(link.beat - index - 0.5))) } }
            Rune { visible: link.kind === "none"; name: "slash"; size: 0.8; color: link.stroke; fade: 1 } }
    }
    Fold { id: blue; on: SystemState.btOn; gap: 2; tall: Theme.barHeight
        Sign { id: bind; width: 44; rest: SystemState.btConnected > 0 ? 1 : 0.8; sat: SystemState.btConnected > 0 ? 1.1 : 0.6; onClicked: sys.shell.settingsRequested("bt")
            Rune { name: "bind"; size: 0.9; color: bind.stroke; light: bind.light; strength: bind.strength; run: bind.run; fade: 0.7 } } }
    Sign { id: wheel; width: 72; rest: 0.8; sat: 0.7; onClicked: sys.shell.settingsRequested("")
        Spin { id: spin; speed: wheel.hovered ? 50 : SystemState.systemBusy ? 22 : 0; inertia: 0.9 }
        Rune { name: "wheel"; size: 0.9; x: 5; y: 2; color: wheel.stroke; light: wheel.light; strength: wheel.strength; run: wheel.run; rotation: spin.angle; fade: 0.8 }
        Rune { name: "wheelet"; size: 0.9; x: -24; y: -19; color: wheel.stroke; strength: 0.65 * wheel.strength; rotation: -spin.angle * 8 / 6 + 10; fade: 0.8 } }
}
