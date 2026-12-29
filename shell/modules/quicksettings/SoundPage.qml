// Detail page: output and input, each with its level and its devices.
import QtQuick
import QtQuick.Layouts
import ".."

QsPage {
    id: page

    property var devices: null         // SoundDevices
    signal back()

    PageHeader { title: "Sound"; onBack: page.back() }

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
            spacing: 8

            Eyebrow { Layout.leftMargin: 6; Layout.bottomMargin: 2; text: part.modelData.title }
            LevelPill {
                node: part.node
                mic: !part.modelData.sink
                maxVol: part.modelData.sink ? 1.5 : 1
            }
            Repeater {
                model: part.modelData.sink ? page.devices.sinks : page.devices.sources
                DevRow {
                    required property var modelData
                    icon: part.modelData.icon
                    label: page.devices.name(modelData)
                    active: part.node === modelData
                    onClicked: page.devices.use(modelData)
                }
            }
        }
    }
}
