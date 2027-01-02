// Icon, title and disclosure arrow open the details. Only the separate
// switch changes state, including while a detail page is already open.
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
        from: card.height / 2; across: card.switchable ? card.width - 44 : 37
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
        anchors.rightMargin: toggle.visible ? toggle.width + 14 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: card.glyphic ? 28 : 14
        anchors.rightMargin: 14
        spacing: 12

        Item {
            implicitWidth: 46
            implicitHeight: 46
            IconDisc {
                anchors.fill: parent
                icon: card.icon
                on: card.on
                sunk: card.inked || Theme.milk && card.written
                opacity: card.glyphic ? 0 : 1 - card.signing
            }
            LineSign {
                anchors.centerIn: parent
                name: card.sign
                size: 42
                line: 4.2
                color: card.written ? Theme.onDye : Theme.text
                opacity: color.a * card.signing
                visible: opacity > 0
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: card.title + (card.sign !== "" ? " 󰅂" : "")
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
        // The entire end of the row belongs to the switch. Keep a gap
        // between its target and the disclosure cue beside the title.
        Item {
            id: toggle
            visible: card.switchable
            implicitWidth: 60
            Layout.fillHeight: true
            readonly property color ink: card.written ? Theme.onDye : card.on ? Theme.accent : Theme.textDim
            Rectangle {
                anchors.centerIn: parent
                width: 44; height: 24; radius: 12
                color: "transparent"
                antialiasing: true
                border.width: 2
                border.color: toggle.ink
                scale: toggleArea.pressed ? 0.94 : toggleArea.containsMouse ? 1.06 : 1
                Behavior on scale { Spring { kind: "press" } }
                Rectangle {
                    width: 14; height: 14; radius: 7
                    antialiasing: true
                    x: card.on ? parent.width - width - 5 : 5
                    y: 5
                    color: toggle.ink
                    Behavior on x { Spring { kind: "snappy" } }
                }
            }
            MouseArea {
                id: toggleArea
                anchors.fill: parent
                anchors.rightMargin: -14
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.switched()
            }
        }
        Text {
            visible: card.sign === ""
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
