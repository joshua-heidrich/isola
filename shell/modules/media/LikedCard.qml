// =============================================================================
// The liked songs: not one of the playlists but the user's own collection, so
// they are no tile but a card across all of them, filled with the accent. A
// large heart runs out of it, and beats once when the card is hovered or chosen.
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../../theme"
import ".."

ClippingRectangle {
    id: card

    property bool current: false
    readonly property bool on: current || area.containsMouse
    signal picked()
    onOnChanged: if (on) beat.restart()

    implicitHeight: 88
    radius: Theme.corner(20)
    color: Theme.fill
    scale: area.pressed ? 0.985 : 1
    Behavior on scale { Spring { kind: "press" } }

    // Deeper towards the heart
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.3; color: "transparent" }
            GradientStop { position: 1; color: Theme.veil(Theme.accentFg, 0.42) }
        }
    }
    Text {
        id: heart
        anchors { right: parent.right; rightMargin: 96; verticalCenter: parent.verticalCenter; verticalCenterOffset: 14 }
        text: "󰋑"
        color: Theme.accent
        opacity: Theme.liquid ? 0.68 : 0.55      // ice
        rotation: -14
        font { family: Theme.headFont; pixelSize: 150 }
        SequentialAnimation {
            id: beat
            NumberAnimation { target: heart; property: "scale"; to: 1.12; duration: Theme.animBase; easing.type: Easing.OutCubic }
            Spring { target: heart; property: "scale"; to: 1; kind: "pop" }
        }
    }
    HoverGlow { onAccent: true; reach: 220; radius: card.radius }

    Row {
        anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
        spacing: 18
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !Theme.liquid
            text: "󰋑"
            color: Theme.accentFg
            font { family: Theme.headFont; pixelSize: 34 }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                text: "Liked Songs"
                color: Theme.accentFg
                font { family: Theme.headFont; pixelSize: Theme.fontTitle; bold: true }
            }
            Text {
                text: "Everything you liked"
                color: Theme.accentFg
                opacity: 0.75
                font { family: Theme.font; pixelSize: Theme.fontCaption - 2 }
            }
        }
    }
    Rectangle {
        anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
        width: 46
        height: 46
        radius: Theme.pill
        color: Theme.liquid ? Theme.fill : Theme.accentFg
        scale: card.on ? 1.08 : 1
        Behavior on scale { Spring { kind: "pop" } }
        Text {
            anchors.centerIn: parent
            text: "󰐊"
            color: Theme.accent
            font { family: Theme.font; pixelSize: 24 }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: card.picked() }
}
