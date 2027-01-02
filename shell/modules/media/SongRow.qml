// =============================================================================
// A search result in the media island: a song, or one of the user's playlists
// whose name matches. The one that is playing has its title in the accent.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../theme"
import ".."

Item {
    id: row

    property var entry: ({})
    readonly property bool isList: entry.artist === undefined
    property bool current: false
    property bool playing: false
    signal picked()

    HoverField { selection: true; active: row.current; radius: Theme.corner(16) }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 16
        spacing: 14

        ClippingRectangle {
            readonly property int glassRole: Plate.Control
            implicitWidth: 44
            implicitHeight: 44
            radius: Theme.corner(10)
            color: row.entry.liked ? Theme.fill : Theme.card
            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: row.entry.liked ? "󰋑" : row.isList ? "󰲸" : "󰝚"
                color: row.entry.liked ? Theme.accentFg : Theme.accent
                font { family: Theme.font; pixelSize: 20 }
            }
            Image {
                id: art
                anchors.fill: parent
                source: row.entry.art ?? ""
                sourceSize: Qt.size(100, 100)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: row.entry.name ?? ""
                textFormat: Text.PlainText
                color: row.playing ? Theme.accent : Theme.text
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontBody - 2; bold: true }
            }
            Text {
                Layout.fillWidth: true
                text: row.entry.liked ? "Everything you liked" : row.isList ? "Your playlist"
                    : row.entry.artist + (row.entry.album && row.entry.album !== row.entry.name ? "  ·  " + row.entry.album : "")
                textFormat: Text.PlainText
                color: Theme.textDim
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
            }
        }
        Text {
            text: row.isList ? (row.entry.count > 1 ? row.entry.count + " songs" : "")
                : Math.floor(row.entry.seconds / 60) + ":" + String(row.entry.seconds % 60).padStart(2, "0")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: row.picked()
        onPositionChanged: row.hovered()
    }
    signal hovered()
}
