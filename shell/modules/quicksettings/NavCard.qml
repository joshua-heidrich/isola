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
    property bool grouped: false       // a row of a CardGroup, which is its pane
    // Extra content before the arrow
    default property alias trailing: extra.data
    signal clicked()
    signal switched()

    Layout.fillWidth: true
    implicitHeight: Theme.liquid ? 88 : grouped ? 82 : Theme.milk ? 76 : 74
    radius: Theme.slab(20)
    color: grouped ? Qt.rgba(0, 0, 0, 0) : chosen && !Theme.milk ? Theme.fill : Theme.card
    // Milk: the chosen one of a list lies on a pane, the others on the sheet
    readonly property bool inked: chosen && !Theme.milk
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        color: Theme.chip
        visible: opacity > 0
        opacity: card.chosen && Theme.milk ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    // Milk: what is on is clear glass as a whole, written on in black, with its sign engraved in it, large
    // (a list beside a page only leads there, and which one is open is what it has to say)
    property bool listed: false
    readonly property bool open: Theme.milk && on && !listed
    readonly property int place: grouped && parent ? Array.from(parent.children).indexOf(card) : 0
    Opening {
        id: opening
        on: card.open
        color: Theme.fill
        from: card.height / 2; across: 37
        above: card.grouped && card.place > 0
        below: card.grouped && card.place < card.parent.children.length - 1
    }
    readonly property bool written: open || Theme.milk && opening.way > 0.2
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    emblem: glyphic ? icon : ""; emblemAt: "left"; emblemLit: on ? 1 : 0; near: area.containsMouse || head.lit
    scale: area.pressed ? 0.98 : 1
    Behavior on scale { Spring { kind: "press" } }
    HoverGlow { active: !card.grouped; reach: 170 }
    HoverField { visible: card.grouped; active: card.grouped && !card.chosen && !card.open && area.containsMouse; anchors.margins: 5; radius: Math.max(4, card.radius - 5) }

    // The pointer on it lights all of it
    Rectangle {
        anchors.fill: parent
        radius: opening.radius
        topLeftRadius: opening.topLeftRadius; topRightRadius: opening.topRightRadius
        bottomLeftRadius: opening.bottomLeftRadius; bottomRightRadius: opening.bottomRightRadius
        color: Theme.hoverOn(card)
        visible: opacity > 0
        opacity: card.open && opening.way > 0.98 && (area.containsMouse || graver.containsMouse) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    // It is in the glass, and comes and goes with it. (Where the card has a switch the sign is that then)
    Item {
        width: Math.max(0, opening.x + opening.width - (1 - Math.min(1, opening.wide)) * opening.height / 2)
        height: parent.height
        clip: width < card.width
        visible: Theme.milk && opening.way > 0.3
        Text {
            id: engraving
            x: card.width - 56 - 72; width: 72
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: card.icon
            color: Theme.etched
            scale: graver.pressed ? 0.92 : graver.containsMouse ? 1.08 : 1
            Behavior on scale { Spring { kind: "press" } }
            font { family: Theme.font; pixelSize: 74 }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.clicked() }
    MouseArea {
        id: graver
        x: card.width - 128; width: 72; height: card.height
        enabled: card.open && card.switchable
        visible: enabled
        hoverEnabled: true
        onClicked: card.switched()
    }

    RowLayout {
        anchors.fill: parent
        // (where the glass is open the disc is gone, and what is written moves up to its place)
        anchors.leftMargin: (Theme.liquid ? 4 : card.glyphic ? 28 : 14) - (Theme.milk && !card.glyphic ? 52 * Math.max(0, Math.min(1.1, opening.way)) : 0)
        anchors.rightMargin: 14
        spacing: 12

        IconDisc {
            id: head
            icon: card.icon
            on: card.on
            sunk: card.inked || Theme.milk && card.written
            clickable: card.switchable && !card.open
            onClicked: card.switched()
            opacity: card.glyphic ? 0 : Theme.milk ? 1 - Math.min(1, opening.way / 0.4) : 1      // the emblem stands in its place
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: card.title
                color: card.inked || card.written ? Theme.accentFg : Theme.text
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
            }
            Text {
                Layout.fillWidth: true
                text: card.subtitle
                color: card.inked || card.written ? Theme.accentFg : Theme.textDim
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
            }
        }
        Row { id: extra; visible: children.length > 0 }
        Text {
            text: "󰅂"
            color: card.inked || card.written ? Theme.accentFg : Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontBody }
            transform: Translate {
                x: area.containsMouse ? 3 : 0
                Behavior on x { Spring { kind: "press" } }
            }
        }
    }
}
