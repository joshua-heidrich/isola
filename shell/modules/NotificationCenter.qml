// =============================================================================
// Notification center (Dynamic Island out of the center pill, opened
// with its bell). The history of the NotificationStore:
//   header   "Notifications" with a composed caption ("4 notifications
//            from 2 apps · Do not disturb"), the Do-not-disturb bell and
//            clear-all on the right
//   stacks   one per app, newest app first. Collapsed, the latest
//            notification lies on top and the older ones peek out below it
//            as slim lips (like iOS); a click on the stack fans it out into
//            single cards, "show less" folds it back
//   cards    see notifications/NotificationCard.qml: a click runs the
//            default action and closes the island, the corner button
//            dismisses (on a collapsed stack: the whole stack)
//   empty    a big muted bell, "All caught up"
// Cards and stacks fold away before they are dismissed, new ones unfold
// in place. Opening marks everything seen (the bell stops glowing).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"
import "../liquid"
import "../scenes"
import "./notifications"

IslandPanel {
    id: nc
    sign: "notifications"
    scene: Component { NotificationScene { panel: nc } }

    // Data backend (NotificationStore), wired up by the shell
    property var store: null

    panelWidth: 600
    fitPill: false
    cascade: col
    // Never taller than the space above the screen edge; the history
    // scrolls when it outgrows it
    panelHeight: Math.min((host ? host.height : 1600) - 120, col.implicitHeight + 36)
    focusTarget: content

    readonly property int count: store?.count ?? 0
    readonly property int apps: store?.groupKeys.length ?? 0
    readonly property bool dnd: store?.dnd ?? false

    // Relative ages tick while the island is open
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: nc.shown; onTriggered: nc.now = Date.now() }

    // Stacks that are fanned out, by app key
    property var fanned: ({})
    function toggleFan(key) {
        const f = Object.assign({}, fanned);
        f[key] = !f[key];
        fanned = f;
    }

    // Notifications that arrive while the island is open unfold in place;
    // the ones it opened with are simply there
    property real openedAt: 0

    // Clear all: every stack folds away first, then the store empties
    property bool clearing: false
    function clearAll() {
        if (count === 0 || clearing) return;
        clearing = true;
        clearTimer.restart();
    }
    Timer {
        id: clearTimer
        interval: 200
        onTriggered: {
            nc.store?.closeAll();
            nc.clearing = false;
        }
    }

    onAboutToOpen: {
        now = Date.now();
        openedAt = now;
        fanned = ({});
        clearing = false;
        store?.markSeen();
    }
    Connections {
        target: nc.store
        function onArrived() { if (nc.shown) nc.store.markSeen(); }
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true

        Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: col.implicitHeight + 36
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: col
                anchors { top: parent.top; left: parent.left; right: parent.right }
                anchors.margins: 18
                spacing: 14

                // ---- Header ----
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 6
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            // A nested layout only stretches if something in
                            // it does: this keeps the buttons on the right
                            Layout.fillWidth: true
                            text: "Notifications"
                            color: Theme.headline
                            font { family: Theme.headFont; pixelSize: Theme.islandFontSize + 6; bold: true }
                        }
                        Text {
                            visible: nc.count > 0
                            text: nc.count + (nc.count === 1 ? " notification" : " notifications")
                                + (nc.apps > 1 ? " from " + nc.apps + " apps" : "")
                                + (nc.dnd ? "  ·  Do not disturb" : "")
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                        }
                    }

                    GlyphButton {
                        // Do not disturb: the struck bell, in the accent while on
                        text: nc.dnd ? "󰂛" : "󰂚"
                        active: nc.dnd
                        font.pixelSize: Theme.islandFontSize + 4
                        hitMargin: 10
                        onClicked: { if (nc.store) nc.store.dnd = !nc.store.dnd; }
                    }
                    GlyphButton {
                        text: "󰎟"
                        font.pixelSize: Theme.islandFontSize + 4
                        hitMargin: 10
                        enabled: nc.count > 0
                        opacity: nc.count > 0 ? 1 : 0.25
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        onClicked: nc.clearAll()
                    }
                }

                // ---- Empty: a big muted bell ----
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 230
                    visible: opacity > 0.01
                    opacity: nc.count === 0 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: nc.dnd ? "󰂛" : "󰂜"
                            color: Theme.textDim
                            opacity: 0.4
                            font { family: Theme.headFont; pixelSize: 76 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "All caught up"
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.islandFontSize; bold: true }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: nc.dnd ? "Do not disturb is on" : "New notifications land here"
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                        }
                    }
                }

                // ---- Stacks, one per app ----
                Column {
                    Layout.fillWidth: true
                    visible: nc.count > 0 || nc.clearing

                    Repeater {
                        model: ScriptModel { values: nc.store ? nc.store.groupKeys : [] }

                        Item {
                            id: grp
                            required property var modelData
                            readonly property string key: modelData
                            readonly property var entries: nc.store ? nc.store.entriesOf(key) : []
                            readonly property int size: entries.length
                            readonly property bool fanned: size > 1 && nc.fanned[key] === true
                            readonly property bool stacked: size > 1 && !fanned
                            readonly property int lips: Math.min(Math.max(size - 1, 0), 2)

                            // Fan-out and lips, each as one eased 0..1
                            property real fanP: fanned ? 1 : 0
                            Behavior on fanP { Spring { kind: "snappy" } }
                            property real lipP: stacked ? 1 : 0
                            Behavior on lipP { Spring { kind: "snappy" } }

                            // Presence: unfolds when it arrives while the island
                            // is open, folds away before it is dismissed
                            readonly property bool fresh: size > 0 && entries[0].at.getTime() > nc.openedAt
                            property bool born: false
                            property bool leaving: false
                            property real presence: born && !leaving && !nc.clearing ? 1 : 0
                            Behavior on presence {
                                enabled: nc.shown && (grp.fresh || grp.leaving || nc.clearing)
                                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                            }
                            Component.onCompleted: born = true

                            function leave() {
                                leaving = true;
                                leaveTimer.start();
                            }
                            Timer {
                                id: leaveTimer
                                interval: 200
                                onTriggered: nc.store?.dismissGroup(grp.key)
                            }

                            readonly property real fanHeaderH: 44
                            readonly property real fullH: cards.y + cards.height + 8 * grp.lips * grp.lipP
                            width: parent.width
                            height: (fullH + 10) * presence
                            property real there: presence
                            opacity: Theme.milk ? 1 : there
                            layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
                            layer.effect: CodeFade { strength: grp.there; least: 0.5 }
                            clip: true

                            // ---- Fanned out: app name, fold back, clear the stack ----
                            RowLayout {
                                width: parent.width
                                height: grp.fanHeaderH
                                opacity: grp.fanP
                                visible: opacity > 0.01
                                spacing: 10
                                Text {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 6
                                    text: grp.size > 0 ? (grp.entries[0].n.appName || "System") : ""
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 1; bold: true }
                                    elide: Text.ElideRight
                                }
                                GlyphButton {
                                    text: "󰅃"
                                    font.pixelSize: Theme.islandFontSize + 2
                                    onClicked: nc.toggleFan(grp.key)
                                }
                                GlyphButton {
                                    text: "󰅖"
                                    font.pixelSize: Theme.islandFontSize
                                    onClicked: grp.leave()
                                }
                            }

                            // ---- The cards ----
                            Column {
                                id: cards
                                y: grp.fanHeaderH * grp.fanP
                                width: parent.width

                                Repeater {
                                    model: ScriptModel { values: grp.entries }

                                    Item {
                                        id: slot
                                        required property var modelData
                                        required property int index
                                        readonly property bool front: index === 0
                                        readonly property bool open: front || grp.fanned
                                        property bool leaving: false
                                        property real p: open && !leaving ? 1 : 0
                                        Behavior on p { enabled: nc.shown; Spring { kind: "snappy" } }

                                        function leave() {
                                            leaving = true;
                                            slotTimer.start();
                                        }
                                        Timer {
                                            id: slotTimer
                                            interval: Theme.springs.snappy.ms
                                            onTriggered: slot.modelData.n.dismiss()
                                        }

                                        width: cards.width
                                        height: Math.max(0, (card.implicitHeight + (front ? 0 : 8)) * p)
                                        property real there: Math.min(1, p)
                                        opacity: Theme.milk ? 1 : there
                                        layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
                                        layer.effect: CodeFade { strength: slot.there; least: 0.5 }
                                        clip: true

                                        NotificationCard {
                                            id: card
                                            y: slot.front ? 0 : 8
                                            width: parent.width
                                            entry: slot.modelData
                                            store: nc.store
                                            now: nc.now
                                            stackMore: grp.stacked && slot.front ? grp.size - 1 : 0
                                            onActivated: {
                                                if (grp.stacked && slot.front) nc.toggleFan(grp.key);
                                                else if (nc.store && nc.store.activate(slot.modelData.n)) nc.close();
                                            }
                                            onDismissRequested: {
                                                if (grp.stacked && slot.front) grp.leave();
                                                else slot.leave();
                                            }
                                        }
                                    }
                                }
                            }

                            // ---- Lips: the stacked cards behind, peeking out
                            // below the front card, each a little narrower ----
                            Repeater {
                                model: 2
                                Item {
                                    required property int index
                                    readonly property int depth: index + 1
                                    visible: depth <= grp.lips && grp.lipP > 0.01
                                    x: 14 * depth
                                    y: cards.y + cards.height + 8 * index * grp.lipP
                                    width: parent.width - 28 * depth
                                    height: 8 * grp.lipP
                                    clip: true
                                    Plate {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                        height: 40
                                        radius: Theme.corner(20)
                                        color: Theme.veil(Theme.textDim, depth === 1 ? 0.07 : 0.045)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
