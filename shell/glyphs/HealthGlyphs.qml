// The state of the system: updates and the score of the newest audit. The tray
// is the button for what is under way (update, pause, go on, restart); without
// an action it opens the System sheet, the shield its Security tab.
import QtQuick
import "../theme"
import "../tiles"
TileGroup {
    id: health
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    gap: 8; tall: Theme.barHeight
    HealthState { id: now; updater: health.shell.updater; auditor: health.shell.auditor }
    Sign {
        id: box
        hue: now.level < 0 ? Theme.accent : Theme.level(now.level)
        alarm: Math.max(0, Math.min(1, (now.level - 0.45) / 0.3))
        sat: now.mode === "unknown" ? 0.3 : now.mode === "current" ? 0.7 : 1
        rest: now.mode === "current" || now.mode === "unknown" ? 0.74 : 0.9
        onClicked: if (now.action !== "") now.updater.act(); else health.shell.systemRequested()
        readonly property bool wide: now.busy || now.steps > 0
        property real grown: wide ? 1 : 0
        Behavior on grown { Spring { kind: "smooth" } }
        readonly property real words: Math.max(word.length + (now.count !== "" ? tally.length + 10 : 0), 96)
        width: 60 + grown * (words + 14)
        readonly property bool pouring: now.busy && !now.waiting || now.action === "down" && live > 0.4
        property real fall: 0
        SequentialAnimation on fall { running: box.pouring; loops: Animation.Infinite; onStopped: box.fall = 0
            NumberAnimation { from: 0; to: 1; duration: 900; easing.type: Easing.InOutSine } PauseAnimation { duration: now.busy ? 400 : 120 } }
        readonly property bool acting: hovered && now.action !== "" && now.action !== "down"
        readonly property string sign: acting ? now.action : now.mode === "current" ? "check" : now.mode === "failed" ? "alert"
            : now.mode === "paused" ? "pause" : now.mode === "restart" && now.label === "" ? "turn" : ""
        readonly property bool loose: sign === "" || sign === "check"
        Item {
            id: drawing
            x: 30 - box.width / 2
            SequentialAnimation on opacity { running: now.waiting; loops: Animation.Infinite; onStopped: drawing.opacity = 1; NumberAnimation { to: 0.4; duration: 800; easing.type: Easing.InOutQuad } NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad } }
            Mark { name: "seal"; dy: 5; size: 0.86; foot: 0.4; rotation: 18 * box.live; strength: box.sign === "check" ? box.strength : 0; Behavior on strength { NumberAnimation { duration: 200 } } }
            Mark { name: "tray"; dy: 1; strength: box.sign === "" ? box.strength : 0; foot: 0.3; Behavior on strength { NumberAnimation { duration: 200 } } }
            Mark { name: "arrow"; dy: box.pouring ? -8 + 11 * box.fall : 1; foot: 0.4; strength: box.sign !== "" ? 0 : box.pouring ? Math.sin(Math.PI * box.fall) : box.strength }
            Repeater { model: ["check", "alert", "pause", "play", "turn"]
                Mark { required property string modelData; name: modelData; dy: 5; foot: 0.45; color: modelData === "check" ? box.ink : box.tone; strength: box.sign === modelData ? 1 : 0; size: 0.62 + 0.2 * strength; Behavior on strength { NumberAnimation { duration: 200 } } } }
            Figure { y: box.base; text: now.label !== "" ? now.label : now.mode === "unknown" ? "–" : ""; color: box.ink; opacity: box.loose ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
        }
        // ---- What is going on: a word, and the way so far ----
        Item {
            x: 68 - box.width / 2
            opacity: Math.max(0, 2 * box.grown - 1)
            visible: opacity > 0
            Figure { id: word; centered: false; y: -4; size: 19
                property string last; readonly property string say: now.busy ? now.activity : now.mode === "restart" ? "Restart" : now.mode === "failed" ? "Failed" : "Paused"
                onSayChanged: if (box.wide) last = say
                Component.onCompleted: last = say
                text: last; color: box.ink }
            Figure { id: tally; centered: false; x: word.length + 10; y: -3; size: 15; weight: Font.Medium; text: now.count; color: box.tone }
            // One piece for every step
            Row { y: 15; spacing: 3
                Repeater { model: Math.max(1, now.steps)
                    Rectangle { required property int index; readonly property int n: Math.max(1, now.steps)
                        width: (box.words - 3 * (n - 1)) / n; height: 5; radius: 2.5; color: Qt.rgba(box.tone.r, box.tone.g, box.tone.b, 0.26)
                        readonly property real done: Math.max(0, Math.min(1, now.progress * n - index))
                        Rectangle { width: Math.max(height, parent.width * parent.done); visible: parent.done > 0; height: 5; radius: 2.5; color: box.light; Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } } } } } }
        }
    }
    Sign {
        id: shield
        hue: now.scoreColor
        sat: now.latest ? 0.9 : 0.3
        alarm: now.alarm ? 1 : now.latest ? Math.max(0, Math.min(1, (75 - Number(now.score)) / 25)) : 0
        rest: now.alarm ? 0.95 : 0.85
        width: now.next !== "" ? 112 : 58
        Behavior on width { Spring { kind: "snappy" } }
        onClicked: health.shell.securityRequested()
        property real shown: now.latest ? Number(now.score) / 100 : 0
        Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        Item { x: 29 - shield.width / 2
            Mark { name: "shield"; level: shield.shown }
            Figure { y: shield.base; text: now.score; color: shield.ink }
            Item { visible: now.next !== ""
                Mark { name: "arrow"; dx: 38; dy: 15 - 2 * shield.live; size: 0.46; rotation: 180; color: shield.light; foot: 1 }
                Figure { x: 65; y: shield.base; text: now.next; color: shield.ink } } }
    }
}
