// CPU, memory and GPU. Pale while there is room, then yellow to red. A click
// opens the Activity sheet on that value.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: loads
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    gap: 4; tall: Theme.barHeight
    component Load: Sign {
        property int load: 0
        readonly property real heat: Math.max(0, Math.min(1, (load - 60) / 35))
        hue: heat > 0 ? Theme.level(0.4 + 0.6 * heat) : Theme.accent
        sat: heat > 0 ? 1.1 : 0.6
        alarm: heat
        rest: 0.8 + 0.2 * heat
        width: 66
        RuneText { text: parent.parent.load; size: text.length > 2 ? 15 : 18; color: parent.parent.ink; z: 1 }
    }
    Load { id: cpu; load: SystemState.cpu; onClicked: loads.shell.activityRequested("cpu")
        Rune { name: "ingwaz"; color: cpu.stroke; light: cpu.light; strength: cpu.strength; run: cpu.run } }
    Load { id: mem; load: SystemState.mem; width: 72; onClicked: loads.shell.activityRequested("mem")
        property real scan: -2
        NumberAnimation on scan { running: mem.live > 0.01; from: -2; to: 9; duration: 1400; loops: Animation.Infinite; onStopped: mem.scan = -2 }
        Rune { name: "rails"; color: mem.stroke; light: mem.light; strength: mem.strength; run: mem.run; fade: 0.7 }
        // Seven notches along both staves, lit as far as it is in use
        Repeater { model: 14
            Rune { required property int index; readonly property int i: index % 7; readonly property bool up: index < 7
                readonly property real lit: Math.max(0, Math.min(1, mem.load / 100 * 7 - i))
                name: "notch"; x: (i - 3) * 8; y: (up ? -17.5 : 17.5); rotation: up ? 0 : 180; fade: 1; color: lit > 0 ? mem.light : mem.stroke
                strength: (up ? 1 : 0.6) * (0.2 + 0.8 * lit) + 0.5 * mem.live * Math.max(0, 1 - Math.abs(mem.scan - i)) } } }
    Load { id: gpu; load: SystemState.gpu; onClicked: loads.shell.activityRequested("gpu")
        Spin { id: spin; speed: gpu.hovered ? 160 + 3 * gpu.load : 0; inertia: 0.8 }
        Rune { name: "arms"; color: gpu.stroke; light: gpu.light; strength: gpu.strength; run: gpu.run; rotation: spin.angle; fade: 0.8 } }
}
