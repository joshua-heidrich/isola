// The card opens the details, as the arrow at its end says. Only the
// switch before it changes state, including while a detail page is open.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: card
    glassRole: grouped ? Plate.Control : Plate.RowLabel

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
        from: card.height / 2; across: card.switchable ? line.x + toggle.x + toggle.width / 2 : 37 + 6 * card.signing
        above: card.grouped && card.place > 0
        below: card.grouped && card.place < card.parent.children.length - 1
    }
    readonly property bool written: open || Theme.milk && opening.way > 0.2
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    emblem: glyphic ? icon : ""; emblemAt: "left"; emblemLit: on ? 1 : 0; near: area.containsMouse || toggleArea.containsMouse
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
        opacity: card.open && opening.way > 0.98 && area.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }

    RowLayout {
        id: line
        anchors.fill: parent
        anchors.leftMargin: (card.glyphic ? 28 : 14) + 6 * card.signing
        anchors.rightMargin: 14
        spacing: 12

        Item {
            implicitWidth: 46 + 8 * card.signing
            implicitHeight: 46
            IconDisc {
                icon: card.icon
                on: card.on
                sunk: card.inked || Theme.milk && card.written
                opacity: card.glyphic ? 0 : 1 - card.signing
            }
            LinkSign {
                x: 23 - width / 2
                anchors.verticalCenter: parent.verticalCenter
                name: card.sign
                color: card.written ? Theme.onDye : Theme.idle
                opacity: color.a * card.signing
                visible: opacity > 0
            }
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
        // Its target is the whole height of the row, with a gap to the arrow
        Item {
            id: toggle
            visible: card.switchable
            implicitWidth: 50
            Layout.fillHeight: true
            RadioSwitch {
                anchors.centerIn: parent
                on: card.on
                color: card.written ? Theme.onDye : card.on ? Theme.accent : Theme.idle
                scale: toggleArea.pressed ? 0.94 : toggleArea.containsMouse ? 1.06 : 1
                Behavior on scale { Spring { kind: "press" } }
            }
            MouseArea {
                id: toggleArea
                anchors.fill: parent
                anchors.leftMargin: -10
                anchors.rightMargin: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.switched()
            }
        }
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
