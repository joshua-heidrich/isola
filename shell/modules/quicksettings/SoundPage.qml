// Detail page: output and input, each with its level and its devices.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

QsPage {
    id: page

    property var devices: null         // SoundDevices
    property bool standalone: false
    signal back()

    PageHeader { visible: !Theme.milk && !page.standalone; title: "Sound"; onBack: page.back() }

    Repeater {
        model: [
            { title: "OUTPUT", sink: true, icon: "󰓃" },
            { title: "INPUT", sink: false, icon: "󰍬" }
        ]
        ColumnLayout {
            id: part
            required property var modelData
            required property int index
            readonly property var node: modelData.sink ? page.devices.sink : page.devices.source
            Layout.fillWidth: true
            Layout.topMargin: index > 0 ? 14 : 0
            spacing: Theme.milk ? 12 : 8

            Eyebrow { Layout.leftMargin: 6; Layout.bottomMargin: Theme.milk ? 0 : 2; Layout.preferredHeight: Theme.milk ? 28 : implicitHeight; verticalAlignment: Text.AlignVCenter; text: part.modelData.title }
            LevelPill {
                node: part.node
                enabled: !!node?.audio
                device: !node ? (mic ? "No input device" : "No output device")
                    : page.standalone ? page.devices.shortName(node) : ""
                mic: !part.modelData.sink
                maxVol: part.modelData.sink ? 1.5 : 1
            }
            Repeater {
                id: choices
                model: part.modelData.sink ? page.devices.sinks : page.devices.sources
                DevRow {
                    required property var modelData
                    icon: part.modelData.icon
                    label: page.devices.name(modelData)
                    active: part.node === modelData
                    visible: !page.standalone || !active || choices.count > 1
                    onClicked: page.devices.use(modelData)
                }
            }
        }
    }
}
