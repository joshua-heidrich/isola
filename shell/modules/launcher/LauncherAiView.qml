// =============================================================================
// AI view of the launcher (shown when no app matches the query): the chat
// contexts on the left - open chat windows, "new chat", recent sessions -
// and the selected context's transcript on the right. Pure view: the owner
// supplies `entries` and `preview`, reacts to `selectionChanged` (load a
// transcript) and `activated` (send the query there).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

RowLayout {
    id: view

    property var entries: []           // [{ kind, id, title, sub, ... }]
    property string preview: ""        // markdown transcript of the selection
    property bool loading: false       // the transcript is being read
    property bool active: false        // list is only populated while shown
    property alias currentIndex: aiList.currentIndex
    readonly property var currentEntry: aiList.currentItem?.modelData ?? null
    signal selectionChanged()
    signal activated(var entry)

    function moveUp() { aiList.decrementCurrentIndex(); }
    function moveDown() { aiList.incrementCurrentIndex(); }

    spacing: 18

    ListView {
        id: aiList
        Layout.preferredWidth: 360
        Layout.fillHeight: true
        clip: true
        currentIndex: 0
        onCurrentIndexChanged: view.selectionChanged()
        model: view.active ? view.entries : []
        onModelChanged: view.selectionChanged()
        boundsBehavior: Flickable.StopAtBounds

        highlightFollowsCurrentItem: !Theme.milk
        highlight: Glide { at: aiList.currentItem; rightInset: 6; radius: Theme.corner(16); rail: Qt.rect(0, 15, 3, 34) }

        delegate: Item {
            id: aiRow
            required property var modelData
            required property int index
            readonly property bool sel: index === aiList.currentIndex
            width: aiList.width
            height: 64

            HoverField { selection: true; active: aiRow.sel && !Theme.milk; anchors.rightMargin: 6; radius: Theme.corner(16) }
            // Accent rail marks the selection, media-island style
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                radius: 2
                color: Theme.accent
                height: aiRow.sel && !Theme.milk ? 34 : 0
                Behavior on height { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12

                Text {
                    text: "󰚩"
                    color: aiRow.modelData.kind === "resume" ? Theme.textDim : Theme.accent
                    font { family: Theme.font; pixelSize: 22 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: aiRow.modelData.title
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: aiRow.sel }
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: text !== ""
                        Layout.fillWidth: true
                        text: aiRow.modelData.sub || ""
                        color: aiRow.modelData.sub === "working…" ? Theme.accent : Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 5 }
                        elide: Text.ElideRight
                    }
                }
            }

            HoverHandler { onHoveredChanged: if (hovered) aiList.currentIndex = aiRow.index }
            TapHandler { onTapped: view.activated(aiRow.modelData) }
        }
    }

    // Conversation card
    Plate {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theme.corner(18)
        color: Theme.veil(Theme.textDim, 0.07)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10

            Eyebrow { text: "CONVERSATION" }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: pvText.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // Start at the end - the latest reply is what matters
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)

                Text {
                    id: pvText
                    width: parent.width
                    text: view.preview
                    textFormat: Text.MarkdownText
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 3 }
                    wrapMode: Text.Wrap
                }
            }

            Column {
                visible: view.loading
                Layout.fillWidth: true
                Layout.bottomMargin: 40
                spacing: 16
                Repeater {
                    model: [0.9, 0.7, 0.8, 0.45]
                    Skeleton { required property real modelData; required property int index; width: parent.width * modelData; step: index }
                }
            }
            Text {
                visible: view.preview === "" && !view.loading
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 40
                text: "A blank canvas — Enter starts this chat with your message"
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
            }
        }
    }
}
