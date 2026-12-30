// =============================================================================
// The keyboard as data: its rows in the layout that is set, and what every key
// does together with the modifiers that are held (or pinned by a click). Two
// views draw it: scenes/ShortcutScene.qml and shortcuts/KeyboardView.qml.
// =============================================================================
import QtQuick
import Quickshell.Io

Item {
    id: map

    property var sections: []          // keybindings-list.py
    property string query: ""

    property string layout: "us"
    Process {
        running: true
        // What the keyboard in use really has: a second layout may be the active one
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const any = JSON.parse(text).keyboards, real = any.filter(k => !k.name.startsWith("hl-virtual"));
                    const all = real.length > 0 ? real : any, main = all.find(k => k.main) ?? all[0];
                    map.layout = main.layout.split(",")[main.active_layout_index] || "us";
                } catch (e) {}
            }
        }
    }
    // The same keys as they lie on a real keyboard, 15 units wide: { key, x, y, w, h }
    readonly property var keys: {
        const de = ["de", "at", "ch"].includes(layout), fr = ["fr", "be"].includes(layout), iso = de || fr || layout === "gb";
        const top = de ? "1234567890ß´" : fr ? "1234567890)=" : "1234567890-=";
        const r1 = de ? "QWERTZUIOPÜ+" : fr ? "AZERTYUIOP^$" : "QWERTYUIOP[]", r2 = de ? "ASDFGHJKLÖÄ#" : fr ? "QSDFGHJKLMÙ*" : iso ? "ASDFGHJKL;'#" : "ASDFGHJKL;'";
        const r3 = de ? "<YXCVBNM,.-" : fr ? "<WXCVBN,;:!" : iso ? "\\ZXCVBNM,./" : "ZXCVBNM,./";
        const out = [];
        const row = (y, list) => { let x = 0; for (const [key, w, h] of list) { if (key !== null) out.push({ key: key, x: x, y: y, w: w, h: h ?? 1 }); x += w; } };
        const each = s => s.split("").map(k => [k, 1]);
        row(0, [["ESC", 1], ...each(top), ["⌫", 2]]);
        row(1, [["TAB", iso ? 1.75 : 1.5], ...each(r1), iso ? ["↵", 1.25, 2] : ["\\", 1.5]]);
        row(2, [["CAPS", 1.75], ...each(r2), ...(iso ? [] : [["↵", 2.25]])]);
        row(3, [["SHIFT", iso ? 1.25 : 2.25], ...each(r3), [null, 0.75], ["↑", 1]]);
        row(4, [["CTRL", 1.25], ["SUPER", 1.25], ["ALT", 1.25], ["SPACE", 8.25], ["←", 1], ["↓", 1], ["→", 1]]);
        return out;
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
        for (const g of sections) for (const r of g.rows) for (const c of r.combos) {
            const last = c[c.length - 1], keys = /^1\s*…\s*0$/.test(last) ? "1234567890".split("") : [last === "⇥" || last === "⇆" ? "TAB" : last];
            for (const k of keys) out.push({ mods: c.slice(0, -1).filter(m => mods.includes(m)), key: k, label: r.label, group: g.title, combo: c });
        }
        return out;
    }
    function same(a, b) { return a.length === b.length && a.every(k => b.includes(k)); }
    readonly property var here: { const m = {}; for (const e of all) if (same(e.mods, active)) m[e.key] = m[e.key] ?? e; return m; }
    // Keys that are not on it: Print, the volume, the wheel
    readonly property var rest: all.filter(e => same(e.mods, active) && !board.some(r => r.includes(e.key)))
    readonly property var aside: rest.filter(e => !keys.some(k => k.key === e.key))      // of `keys`
    readonly property bool searching: query !== ""
    readonly property var found: {
        const seen = {};
        const words = query.toLowerCase().split(/\s+/).filter(x => x !== "");
        return searching ? all.filter(e => words.every(x => (e.label + " " + e.group + " " + e.combo.join(" ")).toLowerCase().includes(x)) && !seen[e.label + e.combo] && (seen[e.label + e.combo] = true)) : [];
    }
    onQueryChanged: if (query !== "") held = []

    readonly property var modKeys: ({ [Qt.Key_Super_L]: "SUPER", [Qt.Key_Super_R]: "SUPER", [Qt.Key_Meta]: "SUPER", [Qt.Key_Shift]: "SHIFT", [Qt.Key_Control]: "CTRL", [Qt.Key_Alt]: "ALT" })
    function pin(k) { pinned = pinned.includes(k) ? pinned.filter(x => x !== k) : [...pinned, k]; }
    // True when the key was a modifier
    function press(key) {
        const m = modKeys[key];
        if (m && !held.includes(m)) held = [...held, m];
        return !!m;
    }
    function release(key) { const m = modKeys[key]; if (m) held = held.filter(k => k !== m); }
    function title(k) { return k.length > 1 ? k.charAt(0) + k.slice(1).toLowerCase() : k; }
}
