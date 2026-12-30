// Detail page: the paired devices, connected ones first; a click connects
// or disconnects.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

QsPage {
    id: page

    property var links: null           // Links
    signal back()

    PageHeader {
        title: "Bluetooth"
        group: "DEVICES"
        onBack: page.back()
        HeaderChip {
            visible: page.links.btAvailable
            label: page.links.btPowered ? "󰂯 On" : "󰂲 Off"
            on: page.links.btPowered
            onClicked: page.links.setBluetooth(!page.links.btPowered)
        }
    }
    Repeater {
        model: page.links.btKnown ? 0 : 3
        Skeleton {
            required property int index
            Layout.leftMargin: 20
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            implicitWidth: 180 - 30 * (index % 2)
            step: index
        }
    }
    // Nothing to list: say why, with the glyph large and muted
    ColumnLayout {
        visible: page.links.btKnown && (!page.links.btPowered || page.links.btDevices.length === 0)
        Layout.fillWidth: true
        Layout.topMargin: 26
        Layout.bottomMargin: 34
        spacing: 10
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: page.links.btPowered ? "󰂯" : "󰂲"
            color: Theme.textDim
            opacity: 0.4
            font { family: Theme.headFont; pixelSize: 64 }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: !page.links.btAvailable ? "Bluetooth is unavailable"
                : !page.links.btPowered ? "Bluetooth is off" : "No paired devices"
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }
    Repeater {
        model: page.links.btPowered ? page.links.btDevices : []
        DevRow {
            required property var modelData
            icon: modelData.connected ? "󰂱" : "󰂯"
            label: modelData.name
            active: modelData.connected
            busy: page.links.btBusyMac === modelData.mac
            onClicked: page.links.toggleDevice(modelData)
        }
    }
}
