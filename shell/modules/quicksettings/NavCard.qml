// Quick settings card that leads somewhere: icon disc, title, a line of
// state, an arrow. The disc can be a switch of its own (`switchable`); a
// click anywhere else opens the page behind the card.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: card

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool on: false
    property bool switchable: false
    property bool chosen: false        // its page is open
    // Extra content before the arrow
    default property alias trailing: extra.data
    signal clicked()
    signal switched()

    Layout.fillWidth: true
    implicitHeight: Theme.liquid ? 88 : Theme.milk ? 76 : 74
    radius: Theme.cardRadius
    color: chosen && !Theme.milk ? Theme.fill : Theme.card
    Opening { on: card.chosen; color: Theme.fill; across: 14 + head.width / 2 }
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    emblem: glyphic ? icon : ""; emblemAt: "left"; emblemLit: on ? 1 : 0; near: area.containsMouse || head.lit
    scale: area.pressed ? 0.98 : 1
    Behavior on scale { Spring { kind: "press" } }
    HoverGlow { reach: 170 }

    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.clicked() }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.liquid ? 4 : card.glyphic ? 28 : 14
        anchors.rightMargin: 14
        spacing: 12

        IconDisc {
            id: head
            icon: card.icon
            on: card.on
            sunk: card.chosen
            clickable: card.switchable
            onClicked: card.switched()
            opacity: card.glyphic ? 0 : 1      // the emblem stands in its place
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: card.title
                color: card.chosen ? Theme.accentFg : Theme.text
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
            }
            Text {
                Layout.fillWidth: true
                text: card.subtitle
                color: card.chosen ? Theme.accentFg : Theme.textDim
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
            }
        }
        Row { id: extra; visible: children.length > 0 }
        Text {
            text: "󰅂"
            color: card.chosen ? Theme.accentFg : Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontBody }
            transform: Translate {
                x: area.containsMouse ? 3 : 0
                Behavior on x { Spring { kind: "press" } }
            }
        }
    }
}
