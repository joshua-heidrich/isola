// =============================================================================
// Notification scene: the bell comes out of the bar, struck, and how many there
// are stands beside it as large as the desk. What they say runs down the right
// side, without cards: picture, words, room. A stack shows its newest; a click
// on how many more there are fans it out. At the lower edge the stream melts.
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel
    readonly property var store: d.store
    readonly property real side: 0.075 * w
    readonly property int count: d.count

    // Newest first, one per app unless it is fanned out
    readonly property var rows: {
        const out = [];
        for (const key of store?.groupKeys ?? []) {
            const all = store.entriesOf(key), open = d.fanned[key] === true;
            (open ? all : all.slice(0, 1)).forEach((e, i) => out.push({ e: e, key: key, more: i === 0 ? all.length - 1 : 0, open: open, sub: i > 0 }));
        }
        return out;
    }

    Flight {
        id: hero
        x: s.side + 34; y: 420
        width: bell.implicitWidth; height: bell.implicitHeight
        Morph {
            id: bell
            text: s.d.dnd ? "󰂛" : "󰂚"
            color: Theme.text
            font { family: Theme.font; pixelSize: 430; weight: Font.Bold }
            transform: Rotation { id: swing; origin { x: bell.width / 2; y: 60 } }
            SequentialAnimation {
                running: s.open && !s.d.dnd
                PauseAnimation { duration: 330 }
                NumberAnimation { target: swing; property: "angle"; to: 13; duration: 190; easing.type: Easing.OutSine }
                NumberAnimation { target: swing; property: "angle"; to: -9; duration: 330; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: 5; duration: 320; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: -2; duration: 300; easing.type: Easing.InOutSine }
                NumberAnimation { target: swing; property: "angle"; to: 0; duration: 280; easing.type: Easing.InOutSine }
            }
        }
    }
    Rise {
        x: hero.x + hero.width + 70; y: 460
        width: number.implicitWidth; height: 420
        depth: 2
        Morph { id: number; anchors.verticalCenter: parent.verticalCenter; text: s.count; color: Theme.text; font { family: Theme.font; pixelSize: 540; weight: Font.ExtraBold; letterSpacing: -34 } }
    }
    Rise {
        x: s.side + 12; y: 960; width: 1100; height: 90
        Word { text: s.count === 0 ? "All quiet" : s.count === 1 ? "notification" : "notifications"; size: 72 }
        Word { y: 96; visible: s.count > 0; text: s.d.apps === 1 ? "from one app" : "from " + s.d.apps + " apps"; size: 40; dim: true }
    }
    Row {
        x: s.side + 12; y: 1220
        spacing: 130
        Rise {
            Sign { glyph: s.d.dnd ? "󰂛" : "󰂚"; size: 92; label: s.d.dnd ? "Quiet" : "Ringing"; labelSize: 34; on: !s.d.dnd; onClicked: s.store.dnd = !s.store.dnd }
        }
        Rise {
            present: s.count > 0
            Sign { glyph: "󰃢"; size: 92; label: "Clear"; labelSize: 34; onClicked: s.d.clearAll() }
        }
    }

    // ---- What they say ----
    ListView {
        id: list
        x: 0.47 * s.w; y: 170
        width: s.w - s.side - x; height: s.h - y
        topMargin: Math.max(40, Math.min(300, (height - contentHeight) / 2 - 80)); bottomMargin: 220
        spacing: 64
        boundsBehavior: Flickable.DragOverBounds
        model: s.rows
        interactive: contentHeight + 260 > height
        delegate: Rise {
            id: row
            required property var modelData
            required property int index
            readonly property var n: modelData.e.n
            readonly property string body: (n.body || "").replace(/<[^>]*>/g, "").trim()
            readonly property string pic: s.store ? s.store.iconSource(n) : ""
            readonly property var actions: Array.from(n.actions ?? []).filter(a => a.identifier !== "default" && a.text).slice(0, 3)
            // Melts into the lower edge
            readonly property real under: (list.height - 60 - (y - list.contentY) - height / 2) / 260
            depth: 0.7
            width: list.width; height: Math.max(130, words.height)
            opacity: rowBody.gone ? 0 : Math.max(0, Math.min(1, under)) * Math.min(1, 2 * row.body0)
            readonly property real body0: way
            HoverHandler { id: over }
            Item {
                id: rowBody
                property bool gone: s.d.clearing
                anchors.fill: parent
                Item {
                    x: row.modelData.sub ? 90 : 0
                    width: 120; height: 120
                    Image {
                        anchors.fill: parent
                        visible: row.pic !== ""
                        source: row.pic
                        sourceSize: Qt.size(240, 240)
                        fillMode: Image.PreserveAspectFit
                        opacity: 0.6
                        mipmap: true
                    }
                    Word { anchors.centerIn: parent; visible: row.pic === ""; text: (row.n.appName || "S").charAt(0).toUpperCase(); size: 110 }
                }
                Column {
                    id: words
                    x: 170 + (row.modelData.sub ? 90 : 0)
                    width: parent.width - x
                    spacing: 10
                    Item {
                        width: parent.width; height: 40
                        Word { id: app; text: row.n.appName || "System"; size: 28; dim: true }
                        Word { anchors { left: app.right; leftMargin: 26 } text: s.store.relTime(row.modelData.e.at, s.d.now); size: 28; dim: true }
                        Sign {
                            anchors { right: parent.right; top: parent.top }
                            glyph: "󰅖"; size: 44
                            opacity: over.hovered ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            onClicked: row.n.dismiss()
                        }
                    }
                    Word { id: head; width: parent.width - 60; text: row.n.summary; size: 50; tone: row.n.urgency === 2 ? Theme.level(1) : Theme.text }
                    Word { width: parent.width - 60; visible: row.body !== ""; text: row.body; size: 34; dim: true; wrapMode: Text.Wrap; maximumLineCount: over.hovered ? 6 : 2; lineHeight: 1.1 }
                    Row {
                        spacing: 56
                        topPadding: 12
                        visible: row.actions.length > 0 || row.modelData.more > 0
                        Repeater {
                            model: row.actions
                            Item {
                                id: act
                                required property var modelData
                                width: actText.implicitWidth; height: 46
                                Word { id: actText; text: act.modelData.text; size: 34; tone: Theme.accent }
                                Touch { of: actText; onClicked: { act.modelData.invoke(); if (!row.n.resident) row.n.dismiss(); } }
                            }
                        }
                        Item {
                            visible: row.modelData.more > 0
                            width: more.implicitWidth; height: 46
                            Word { id: more; text: row.modelData.open ? "less" : row.modelData.more + " more"; size: 34; dim: true }
                            Touch { of: more; onClicked: s.d.toggleFan(row.modelData.key) }
                        }
                    }
                }
            }
            MouseArea { z: -1; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: s.store.activate(row.n) }
        }
    }
}
