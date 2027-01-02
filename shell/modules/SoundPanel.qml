// The same devices and levels as Settings, one click from the bar.
import QtQuick
import "../theme"
import "./quicksettings"

IslandPanel {
    id: sound
    required property var devices
    sign: "sound"
    expandLeft: true
    panelWidth: Math.min(484, (host?.width ?? 1920) - 32)
    panelHeight: Math.min((host?.height ?? 1080) - 100, page.fullHeight + 2 * inset)
    readonly property int inset: Theme.milk ? 22 : 0
    focusTarget: page
    cascade: page.column
    onAboutToOpen: page.contentY = 0

    Item {
        anchors.fill: parent
        anchors.margins: sound.inset
        SoundPage {
            id: page
            devices: sound.devices
            standalone: true
            current: true
            clip: true
        }
    }
}
