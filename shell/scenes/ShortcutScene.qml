// =============================================================================
// Shortcut scene: the keyboard itself, its letters poured from glass and lying
// loose on the desk. A key that does something is thick, the others are thin.
// Hold Super, Shift, Ctrl or Alt (or click them) and it shows what is left; what
// a key does stands above in large type. Typing without them searches.
// =============================================================================
import QtQuick
import Quickshell.Io
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property real side: 0.075 * w

    // ---- The keys ----
    property string layout: "us"
    Process {
        running: true
        command: ["hyprctl", "-j", "getoption", "input:kb_layout"]
        stdout: StdioCollector { onStreamFinished: { try { s.layout = (JSON.parse(text).str || "us").split(",")[0]; } catch (e) {} } }
    }
    readonly property var board: {
        const de = ["de", "at", "ch"].includes(layout), fr = ["fr", "be"].includes(layout);
        const nums = de ? [..."1234567890", "ß", "´"] : [..."1234567890", "-", "="];
        const r1 = fr ? "AZERTYUIOP" : de ? "QWERTZUIOPÜ" : "QWERTYUIOP", r2 = fr ? "QSDFGHJKLM" : de ? "ASDFGHJKLÖÄ" : "ASDFGHJKL", r3 = fr ? "WXCVBN" : de ? "YXCVBNM" : "ZXCVBNM";
        return [
            ["ESC", ...nums, "⌫"],
            ["TAB", ...r1.split(""), ...(de ? ["+"] : [])],
            ["", ...r2.split(""), "↵"],
            ["SHIFT", ...r3.split(""), ",", ".", "↑"],
            ["CTRL", "SUPER", "ALT", "SPACE", "←", "↓", "→"]
        ];
    }
    readonly property var mods: ["SUPER", "SHIFT", "CTRL", "ALT"]
    property var held: []               // by the keyboard
    property var pinned: ["SUPER"]      // by a click
    readonly property var active: held.length > 0 ? held : pinned

    // Every way to press anything: { mods, key, label }
    readonly property var all: {
        const out = [];
        for (const g of d.sections) for (const r of g.rows) for (const c of r.combos) {
            const last = c[c.length - 1], keys = /^1\s*…\s*0$/.test(last) ? "1234567890".split("") : [last === "⇥" || last === "⇆" ? "TAB" : last];
            for (const k of keys) out.push({ mods: c.slice(0, -1).filter(m => mods.includes(m)), key: k, label: r.label, group: g.title, combo: c });
        }
        return out;
    }
    function same(a, b) { return a.length === b.length && a.every(k => b.includes(k)); }
    readonly property var here: { const m = {}; for (const e of all) if (same(e.mods, active)) m[e.key] = m[e.key] ?? e; return m; }
    readonly property var rest: all.filter(e => same(e.mods, active) && !board.some(r => r.includes(e.key)))
    property var over: null             // the entry under the pointer
    readonly property bool searching: d.query !== ""
    readonly property var found: {
        const seen = {};
        const words = d.query.toLowerCase().split(/\s+/).filter(x => x !== "");
        return searching ? all.filter(e => words.every(x => (e.label + " " + e.group + " " + e.combo.join(" ")).toLowerCase().includes(x)) && !seen[e.label + e.combo] && (seen[e.label + e.combo] = true)) : [];
    }
    onOverChanged: if (over) last = over
    property var last: null

    readonly property var modKeys: ({ [Qt.Key_Super_L]: "SUPER", [Qt.Key_Super_R]: "SUPER", [Qt.Key_Meta]: "SUPER", [Qt.Key_Shift]: "SHIFT", [Qt.Key_Control]: "CTRL", [Qt.Key_Alt]: "ALT" })
    function pin(k) { pinned = pinned.includes(k) ? pinned.filter(x => x !== k) : [...pinned, k]; }

    // ---- The sign, and what is asked ----
    Flight {
        id: hero
        x: s.side + 24; y: 176
        width: sign.implicitWidth; height: sign.implicitHeight
        Word { id: sign; text: "󰌌"; size: 170; font.letterSpacing: 0 }
    }
    Rise {
        x: s.side + 250; y: 186; width: s.w - 2 * s.side - 250; height: 150
        depth: 1.6
        Ask {
            id: ask
            anchors.fill: parent
            size: 112
            hint: s.over ? s.over.label : "Shortcuts"
            text: s.d.query
            onEdited: t => s.d.query = t
            onKeyed: ev => {
                const m = s.modKeys[ev.key];
                if (ev.key === Qt.Key_Escape && s.searching) { s.d.query = ""; ask.text = ""; }
                else if (ev.key === Qt.Key_Escape) s.d.close();
                else if (m) { if (!s.held.includes(m)) s.held = [...s.held, m]; return; }
                else if (ev.key === Qt.Key_Down) list.incrementCurrentIndex();
                else if (ev.key === Qt.Key_Up) list.decrementCurrentIndex();
                else return;
                ev.accepted = true;
            }
        }
    }
    Keys.onReleased: ev => { const m = modKeys[ev.key]; if (m) held = held.filter(k => k !== m); }
    Connections { target: s.d; function onQueryChanged() { if (s.d.query !== "") s.held = []; } }

    // ---- The keyboard ----
    Column {
        id: keys
        x: s.side; y: 440
        readonly property real cw: (s.w - 2 * s.side) / 13.6
        spacing: 0
        Repeater {
            model: s.board
            Row {
                id: line
                required property var modelData
                required property int index
                x: [0, 0.32, 0.6, 0, 0][index] * keys.cw
                height: 204
                Repeater {
                    model: line.modelData
                    Rise {
                        id: key
                        required property string modelData
                        required property int index
                        readonly property bool mod: s.mods.includes(modelData)
                        readonly property var entry: mod ? null : s.here[modelData] ?? null
                        readonly property bool on: mod ? s.active.includes(modelData) : entry !== null
                        readonly property bool wide: modelData.length > 1
                        // the same all along the row (the workspaces): said once
                        readonly property bool same: index > 0 && entry !== null && s.here[line.modelData[index - 1]]?.label === entry.label
                        readonly property bool long2: entry !== null && s.here[line.modelData[index + 1]]?.label === entry.label
                        present: !s.searching
                        depth: on ? 1.4 : 0.7
                        Behavior on depth { Spring { kind: "glide" } }
                        width: modelData === "" ? 0.4 * keys.cw : modelData === "SPACE" ? 3.6 * keys.cw : modelData === "SHIFT" || modelData === "SUPER" || modelData === "CTRL" ? 1.75 * keys.cw : modelData === "ALT" || modelData === "TAB" || modelData === "ESC" ? 1.3 * keys.cw : keys.cw
                        height: 204
                        Item {
                            id: cap
                            anchors.fill: parent
                            Word {
                                id: letter
                                y: 0
                                text: key.modelData.length > 1 ? key.modelData.charAt(0) + key.modelData.slice(1).toLowerCase() : key.modelData
                                size: key.wide ? 58 : 96
                                topPadding: key.wide ? 34 : 0
                                dim: !key.on
                                tone: key.mod && key.on ? Theme.accent : Theme.text
                            }
                            Word {
                                y: 124; width: key.long2 ? 4 * key.width : key.width - 8
                                text: key.same ? "" : key.entry?.label ?? ""
                                size: 21.5; dim: true
                                wrapMode: Text.WordWrap; maximumLineCount: 2
                            }
                        }
                        Touch {
                            of: cap; room: 0; near: 1.1
                            enabled: key.modelData !== ""
                            onEntered: s.over = key.entry
                            onExited: if (s.over === key.entry) s.over = null
                            onClicked: if (key.mod) s.pin(key.modelData)
                        }
                    }
                }
            }
        }
    }
    // Keys that are not on it: Print, the volume, the wheel
    Flow {
        x: s.side; y: keys.y + keys.height + 24
        width: s.w - 2 * s.side
        spacing: 64
        Repeater {
            model: s.rest.slice(0, 7)
            Rise {
                id: other
                required property var modelData
                present: !s.searching
                width: otherRow.width; height: 52
                Row {
                    id: otherRow
                    spacing: 18
                    Word { text: other.modelData.key.charAt(0) + other.modelData.key.slice(1).toLowerCase(); size: 36 }
                    Word { anchors.verticalCenter: parent.verticalCenter; text: other.modelData.label; size: 21.5; dim: true }
                }
            }
        }
    }

    // ---- What was asked for ----
    Rise {
        present: s.searching
        x: s.side + 250; y: 380; width: s.w - 2 * s.side - 250; height: s.h - 380
        Wheel {
            id: list
            anchors.fill: parent
            model: s.found
            title: m => m.label
            sub: m => m.combo.map(k => k.charAt(0) + k.slice(1).toLowerCase()).join("  ")
        }
        Word { y: 180; visible: s.found.length === 0; text: "Nothing like that"; size: 72; dim: true }
    }
}
