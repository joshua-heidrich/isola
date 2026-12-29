// CPU, memory and GPU: the drawing fills up as far as it is busy. Quiet while
// there is room, then yellow to red. A click opens the Activity sheet.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: loads
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    gap: 8; tall: Theme.barHeight
    component Load: Sign {
        id: l
        property int load: 0
        property real shown: load / 100
        Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        readonly property real heat: Math.max(0, Math.min(1, (load - 60) / 35))
        hue: heat > 0 ? Theme.level(0.4 + 0.6 * heat) : Theme.accent
        sat: heat > 0 ? 1.1 : 0.95
        alarm: heat
        rest: 0.72 + 0.23 * heat
        width: 64
        Figure { text: l.load; y: l.base; color: l.ink; z: 1 }
    }
    Load { id: cpu; load: SystemState.cpu; onClicked: loads.shell.activityRequested("cpu")
        Mark { name: "chip"; level: cpu.shown } }
    Load { id: mem; load: SystemState.mem; width: 68; onClicked: loads.shell.activityRequested("mem")
        Mark { name: "stick"; level: mem.shown; dy: -1; foot: 0.1 } }
    Load { id: gpu; load: SystemState.gpu; onClicked: loads.shell.activityRequested("gpu")
        Spin { id: spin; speed: gpu.hovered ? 160 + 3 * gpu.load : 0; inertia: 0.8 }
        Mark { name: "housing"; foot: 0.2 }
        // Turned with the shade standing still: the head stays bright
        Mark { name: "blades"; rotation: spin.angle; size: 1.04; foot: 0.05; depth: 1.3 } }
}
