// Quick settings card that leads somewhere: icon disc, title, a line of
// state, an arrow. The disc can be a switch of its own (`switchable`); a
// click anywhere else opens the page behind the card.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: card
    glassRole: grouped ? Plate.Control : Plate.Caption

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
    implicitHeight: grouped ? 82 : Theme.milk ? 76 : 74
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

    // Milk, with a `sign` (LineSign): the card says by its light whether it is on. The sign stands in the same place
    // either way, large; what is on is clear glass as a whole, written on in black, and the sign is engraved in it
    // (a list beside a page only leads there, and which one is open is what it has to say: there it has its disc)
    property string sign: ""
    property bool listed: false
    readonly property bool signed: Theme.milk && sign !== "" && !listed
    readonly property bool open: signed && on
    readonly property bool fullyOpen: open && opening.way === 1
    property bool sharedFill: false
    property real signing: signed ? 1 : 0
    Behavior on signing { enabled: card.visible; Spring { kind: "smooth" } }
    readonly property int place: grouped && parent ? Array.from(parent.children).indexOf(card) : 0
    Opening {
        id: opening
        on: card.open
        color: card.sharedFill ? "transparent" : Theme.fill
        from: card.height / 2; across: 37 + 13 * card.signing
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
    // (where the card has a switch the sign is that)
    Item {
        id: mark
        x: 22; width: 56; height: 56
        anchors.verticalCenter: parent.verticalCenter
        visible: card.signing > 0
        scale: graver.pressed ? 0.90 : graver.containsMouse ? 1.07 : 1
        Behavior on scale { Spring { kind: "press" } }
        // Written first and last, engraved as soon as there is glass all around it. What is written lies on the
        // engraving and gives it free: two that fade into each other would be neither on the way
        LineSign {
            name: card.sign
            color: Theme.etched
            visible: opening.way > 0.3
        }
        LineSign {
            name: card.sign
            property color ink: card.written ? Theme.accentFg : Theme.idle
            Behavior on ink { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            color: ink
            opacity: color.a * card.signing * Math.max(0, Math.min(1, 1 - (opening.way - 0.35) / 0.45))
            visible: opacity > 0
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.clicked() }
    MouseArea {
        id: graver
        width: 88; height: card.height
        enabled: card.signed && card.switchable
        visible: enabled
        hoverEnabled: true
        onClicked: card.switched()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: (card.glyphic ? 28 : 14) + 24 * card.signing
        anchors.rightMargin: 14
        spacing: 12

        IconDisc {
            id: head
            icon: card.icon
            on: card.on
            sunk: card.inked || Theme.milk && card.written
            clickable: card.switchable && !card.signed
            onClicked: card.switched()
            opacity: card.glyphic ? 0 : (1 - card.signing) * (card.sign === "" ? 1 : Math.max(0, 1 - opening.way / 0.14))      // the emblem stands in its place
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
                color: card.written ? Qt.alpha(Theme.accentFg, 0.66) : card.inked ? Theme.accentFg : Theme.textDim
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
