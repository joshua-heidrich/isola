// =============================================================================
// A playlist in the media island: its cover, name and number of songs. Under
// the pointer (or the keyboard) a play capsule comes up on the cover.
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../../theme"
import "../../liquid"
import ".."

Item {
    id: tile

    property var playlist: ({})
    property bool current: false
    signal picked()

    HoverField { active: area.containsMouse || tile.current; selection: tile.current; radius: Theme.corner(20); visible: !Theme.liquid }
    // Glass: a lens with the cover under it, that comes closer
    Lens { anchors.fill: undefined; x: 14; y: 14; width: tile.width - 28; height: width; radius: width / 2; rim: 6; scale: cover.scale }

    ClippingRectangle {
        id: cover
        readonly property real edge: Theme.liquid ? 23 : 10
        x: edge; y: edge
        width: tile.width - 2 * edge
        height: width
        radius: Theme.liquid ? width / 2 : Theme.corner(14)
        color: Theme.card
        scale: area.pressed ? 0.96 : Theme.liquid && (area.containsMouse || tile.current) ? 1.06 : 1
        Behavior on scale { Spring { kind: "press" } }

        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: "󰲸"
            color: Theme.accent
            font { family: Theme.headFont; pixelSize: 40 }
        }
        Image {
            id: art
            anchors.fill: parent
            source: tile.playlist.art ?? ""
            sourceSize: Qt.size(300, 300)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
        }
        Plate {
            visible: !Theme.liquid
            anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
            width: 40
            height: 40
            radius: Theme.pill
            color: Theme.solidAccent
            readonly property bool on: area.containsMouse || tile.current
            opacity: on ? 1 : 0
            scale: on ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            Behavior on scale { Spring { kind: "pop" } }
            Text {
                anchors.centerIn: parent
                text: "󰐊"
                color: Theme.solidAccentFg
                font { family: Theme.font; pixelSize: 20 }
            }
        }
    }
    Text {
        id: name
        anchors { left: cover.left; right: cover.right; top: cover.bottom; topMargin: Theme.liquid ? 20 : 8; leftMargin: 2 }
        text: tile.playlist.name ?? ""
        textFormat: Text.PlainText
        color: Theme.text
        elide: Text.ElideRight
        horizontalAlignment: Theme.liquid ? Text.AlignHCenter : Text.AlignLeft
        font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
    }
    Text {
        anchors { left: name.left; right: name.right; top: name.bottom; topMargin: 1 }
        readonly property var count: tile.playlist.count
        text: count === null || count === undefined ? (tile.playlist.owner ?? "")
            : count === 1 ? "1 song" : count + " songs"
        textFormat: Text.PlainText
        color: Theme.textDim
        elide: Text.ElideRight
        horizontalAlignment: name.horizontalAlignment
        font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow - 1 }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.picked()
    }
}
