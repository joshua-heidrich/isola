// CPU, memory and GPU, from green to red. A click opens the Activity sheet on
// that value.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: loads
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    function tone(l) { return Theme.level((l - 40) / 55); }
    Field { load: SystemState.cpu; hue: loads.tone(load); onClicked: loads.shell.activityRequested("cpu") }
    Logs { load: SystemState.mem; hue: loads.tone(load); onClicked: loads.shell.activityRequested("mem") }
    Mine { load: SystemState.gpu; hue: loads.tone(load); onClicked: loads.shell.activityRequested("gpu") }
}
