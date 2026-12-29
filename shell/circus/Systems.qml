// Link, Bluetooth and the gear: the way into the quick settings, each to its
// own page.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: sys
    required property var shell          // Bar.qml, takes the requests
    function part(name) { return ({ net: link, bt: blue })[name] ?? gear; }
    Cans { id: link; kind: SystemState.netKind
        hue: Theme.level(kind === "none" ? 1 : SystemState.netLimited ? 0.65 : 0)
        onClicked: sys.shell.settingsRequested("net") }
    Fold { id: blue; on: SystemState.btOn
        Tooth { paired: SystemState.btConnected > 0; onClicked: sys.shell.settingsRequested("bt") } }
    Roller { id: gear; busy: SystemState.systemBusy; onClicked: sys.shell.settingsRequested("") }
}
