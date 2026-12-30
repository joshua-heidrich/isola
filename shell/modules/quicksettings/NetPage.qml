// Detail page: what the machine is connected through, the Wi-Fi radio and
// the way to the speed test.
import QtQuick
import QtQuick.Layouts
import ".."

QsPage {
    id: page

    property var links: null           // Links
    signal back()
    signal speedtestRequested()

    PageHeader {
        title: "Internet"
        group: "CONNECTED THROUGH"
        onBack: page.back()
        HeaderChip {
            label: "󰖩 Wi-Fi"
            on: page.links.wifiEnabled
            onClicked: page.links.setWifi(!page.links.wifiEnabled)
        }
    }
    Skeleton {
        visible: !page.links.netKnown
        Layout.leftMargin: 20
        Layout.topMargin: 14
        Layout.bottomMargin: 14
        implicitWidth: 180
    }
    Repeater {
        model: page.links.netLines
        InfoRow {
            required property var modelData
            icon: modelData.icon
            label: modelData.label
            note: "Connected"
            on: true
        }
    }
    InfoRow {
        visible: page.links.netKnown && page.links.netLines.length === 0
        icon: "󰤮"
        label: "No connection"
    }
    NavCard {
        icon: "󰓅"
        title: "Speed test"
        subtitle: "How fast the line is right now"
        onClicked: page.speedtestRequested()
    }
}
