// =============================================================================
// One notification as a card: app picture, APP eyebrow with the age, bold
// summary, up to three lines of body, the app's extra actions as chips.
// Under the pointer the age gives way to the dismiss button. As the front of a collapsed stack it carries the stack's size in
// the eyebrow ("+2") and its dismiss button clears the whole stack.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../theme"
import ".."

Plate {
    id: card
    glassRole: Plate.Reading

    required property var entry      // { n: Notification, at: Date }
    property var store: null
    property real now: Date.now()
    property int stackMore: 0        // cards hidden behind this one
    signal activated()               // body click
    signal dismissRequested()        // the corner button

    readonly property var n: entry.n
    readonly property bool critical: n.urgency === 2
    readonly property string pic: store ? store.iconSource(n) : ""
    readonly property string appLabel: (n.appName || "System").toUpperCase()
    readonly property string bodyText: (n.body || "").replace(/<[^>]*>/g, "").trim()
    readonly property var extraActions: {
        const out = [];
        for (const a of n.actions) if (a.identifier !== "default" && a.text) out.push(a);
        return out.slice(0, 3);
    }

    radius: Theme.cardRadius
    color: Theme.veil(Theme.textDim, 0.10)
    implicitHeight: body.implicitHeight + 32
    scale: press.pressed ? 0.985 : 1
    Behavior on scale { Spring { kind: "press" } }

    // The app's picture lies large behind the words, gone towards them
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    Backdrop { visible: card.glyphic; anchors.fill: parent; radius: card.radius; source: card.glyphic ? card.pic : ""; letter: card.appLabel.charAt(0); near: hover.hovered }

    HoverCard {}
    HoverHandler { id: hover }

    // The card itself: below everything else, so the chips and the
    // dismiss button keep their own clicks
    MouseArea {
        id: press
        anchors.fill: parent
        onClicked: card.activated()
    }

    RowLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top }
        anchors.margins: 16
        anchors.leftMargin: card.glyphic ? 84 : 16
        spacing: 14

        // ---- Picture: the notification's image or the app icon, else the
        // app's initial on an accent tint ----
        ClippingRectangle {
            visible: !card.glyphic
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 2
            implicitWidth: 44
            implicitHeight: 44
            radius: Theme.corner(12)
            color: card.pic ? "transparent" : Theme.veil(Theme.accent, 0.18)

            Image {
                anchors.fill: parent
                visible: card.pic !== ""
                source: card.pic
                sourceSize: Qt.size(88, 88)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }
            Text {
                anchors.centerIn: parent
                visible: card.pic === ""
                text: card.appLabel.charAt(0)
                color: Theme.accent
                font { family: Theme.font; pixelSize: Theme.islandFontSize; bold: true }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Eyebrow {
                    Layout.fillWidth: true
                    text: card.appLabel + (card.stackMore > 0 ? "  +" + card.stackMore : "")
                    // Urgent notifications mark themselves in the danger color
                    color: card.critical ? Theme.danger : Theme.textDim
                    elide: Text.ElideRight
                }
                // Gives its place to the dismiss button under the pointer
                Text {
                    text: card.store ? card.store.relTime(card.entry.at, card.now) : ""
                    opacity: hover.hovered ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.n.summary
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.bodyText
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 4 }
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                lineHeight: 1.1
            }

            // ---- The app's own actions ("Reply", "Mark as read") ----
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: card.extraActions.length > 0
                spacing: 8
                Repeater {
                    model: card.extraActions
                    Plate {
                        id: chip
                        required property var modelData
                        implicitWidth: chipLabel.implicitWidth + 28
                        implicitHeight: chipLabel.implicitHeight + 14
                        radius: Theme.pill
                        color: Theme.veil(Theme.textDim, 0.14)
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        scale: chipArea.pressed ? 0.94 : 1
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow { strength: 0.45 }
                        Text {
                            id: chipLabel
                            anchors.centerIn: parent
                            text: chip.modelData.text
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontCaption; bold: true }
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                chip.modelData.invoke();
                                if (!card.n.resident) card.n.dismiss();
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- Dismiss: a small round button in the corner, on hover ----
    Plate {
        anchors { top: parent.top; right: parent.right; topMargin: 12; rightMargin: 12 }
        width: 28
        glassSelected: closeArea.containsMouse || selectionFade.running
        height: 28
        radius: Theme.corner(14)
        color: closeArea.containsMouse ? Theme.fill
            : Theme.veil(Theme.textDim, 0.18)
        Behavior on color { ColorAnimation { id: selectionFade; duration: Theme.animBase; easing.type: Easing.OutCubic } }
        opacity: hover.hovered ? 1 : 0
        scale: !hover.hovered ? 0.6 : closeArea.pressed ? 0.85 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Behavior on scale { Spring { kind: "press" } }
        Text {
            anchors.centerIn: parent
            text: "󰅖"
            color: closeArea.containsMouse ? Theme.accentFg : Theme.text
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: 16 }
        }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            anchors.margins: -6
            enabled: hover.hovered
            hoverEnabled: true
            onClicked: card.dismissRequested()
        }
    }
}
