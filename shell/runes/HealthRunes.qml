// The state of the system: updates and the score of the newest audit. The
// chalice is the button for what is under way (update, pause, go on, restart);
// without an action it opens the System sheet, the shield its Security tab.
import QtQuick
import "../theme"
import "../tiles"
TileGroup {
    id: health
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    gap: 4; tall: Theme.barHeight
    HealthState { id: now; updater: health.shell.updater; auditor: health.shell.auditor }
    Sign {
        id: cup
        hue: now.level < 0 ? Theme.accent : Theme.level(now.level)
        alarm: Math.max(0, Math.min(1, (now.level - 0.45) / 0.3))
        sat: now.mode === "unknown" ? 0.3 : now.mode === "current" ? 0.6 : 1
        rest: now.mode === "current" || now.mode === "unknown" ? 0.8 : 0.95
        onClicked: if (now.action !== "") now.updater.act(); else health.shell.systemRequested()
        readonly property bool wide: now.busy || now.steps > 0
        property real grown: wide ? 1 : 0
        Behavior on grown { Spring { kind: "smooth" } }
        readonly property real words: Math.max(word.length + (now.count !== "" ? tally.length + 9 : 0), 96)
        width: 64 + grown * (words + 14)
        readonly property bool pouring: now.busy && !now.waiting || now.action === "down" && live > 0.4
        property real fall: 0
        SequentialAnimation on fall { running: cup.pouring; loops: Animation.Infinite; onStopped: cup.fall = 0
            NumberAnimation { from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine } PauseAnimation { duration: now.busy ? 500 : 150 } }
        readonly property bool acting: hovered && now.action !== "" && now.action !== "down"
        readonly property string sign: acting ? now.action : now.mode === "current" ? "check" : now.mode === "failed" ? "alert"
            : now.mode === "paused" ? "pause" : now.mode === "restart" && now.label === "" ? "turn" : ""
        Item {
            id: bowl
            x: 32 - cup.width / 2
            SequentialAnimation on opacity { running: now.waiting; loops: Animation.Infinite; onStopped: bowl.opacity = 1; NumberAnimation { to: 0.4; duration: 800; easing.type: Easing.InOutQuad } NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutQuad } }
            Rune { name: "chalice"; color: cup.stroke; light: cup.light; strength: cup.strength; run: cup.run; fade: 0.8 }
            Rune { name: "arrow"; visible: now.mode !== "current" && now.mode !== "unknown"; color: cup.stroke; fade: 1; y: cup.pouring ? -8 + 11 * cup.fall : 0
                strength: cup.pouring ? Math.sin(Math.PI * cup.fall) : cup.strength }
            RuneText { y: 5; text: now.label !== "" ? now.label : now.mode === "unknown" ? "–" : ""; size: text.length > 2 ? 14 : 18; color: cup.ink; opacity: cup.sign === "" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
            Repeater { model: ["check", "alert", "pause", "play", "turn"]
                Rune { required property string modelData; name: modelData; y: 4; color: cup.ink; fade: 1; strength: cup.sign === modelData ? 1 : 0; size: 0.8 + 0.2 * strength; Behavior on strength { NumberAnimation { duration: 200 } } } }
        }
        // ---- What is going on: a word, and a thread that lights up ----
        Item {
            x: 70 - cup.width / 2
            opacity: Math.max(0, 2 * cup.grown - 1)
            visible: opacity > 0
            RuneText { id: word; centered: false; y: -9; size: 14
                property string last; readonly property string say: now.busy ? now.activity : now.mode === "restart" ? "Restart" : now.mode === "failed" ? "Failed" : "Paused"
                onSayChanged: if (cup.wide) last = say
                Component.onCompleted: last = say
                text: last; color: cup.ink }
            RuneText { id: tally; centered: false; x: word.length + 9; y: -8; size: 10.5; text: now.count; color: cup.stroke }
            Rune { name: "thread"; y: 14; size: cup.words / 100; transform: Scale { yScale: 100 / cup.words } color: cup.stroke; strength: 0.35; fade: 1 }
            Item { y: 8; height: 12; clip: true; width: cup.words * Math.max(0, Math.min(1, now.progress)); Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                Rune { name: "thread"; y: 6; size: cup.words / 100; transform: Scale { yScale: 160 / cup.words } color: cup.light; fade: 1 } }
            // One gem for every step
            Repeater { model: now.steps
                Rune { required property int index; name: "gem"; fade: 1; x: 4 + index * (cup.words - 8) / Math.max(1, now.steps - 1); y: 14; color: index <= now.step ? cup.light : cup.stroke
                    size: index === now.step ? 0.95 : 0.5; strength: index <= now.step ? 1 : 0.5; Behavior on size { Spring { kind: "pop" } } } }
        }
    }
    Sign {
        id: shield
        hue: now.scoreColor
        sat: now.latest ? 0.9 : 0.3
        alarm: now.alarm ? 1 : now.latest ? Math.max(0, Math.min(1, (75 - Number(now.score)) / 25)) : 0
        rest: now.alarm ? 1 : 0.85
        width: now.next !== "" ? 118 : 60
        Behavior on width { Spring { kind: "snappy" } }
        onClicked: health.shell.securityRequested()
        Item { x: 30 - shield.width / 2
            Rune { name: "shield"; color: shield.stroke; light: shield.light; strength: shield.strength; run: shield.run }
            Rune { name: "shield"; size: 1 + 0.16 * shield.live; color: shield.stroke; strength: 0.35 * shield.live; fade: 0.3 }
            RuneText { y: 1; text: now.score; size: text.length > 2 ? 14 : 18; color: shield.ink }
            Rune { visible: now.alarm; name: "alert"; y: 19; size: 0.55; color: shield.light; fade: 1 }
            Item { visible: now.next !== ""
                Rune { name: "arrow"; x: 42; y: -22 - 2 * shield.live; size: 0.9; rotation: 180; color: shield.light; fade: 1 }
                RuneText { x: 68; y: 1; text: now.next; size: 18; color: shield.ink } } }
    }
}
