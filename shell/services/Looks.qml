pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"
// Not used here: Quickshell only knows the files of folders that are imported
import "../tiles"
import "../glyphs"
import "../village"
import "../galaxy"
import "../circus"

// =============================================================================
// The looks of the shell. A look is a folder with a Look.qml: its bar, its
// fonts and colors (Theme.skin), and how islands, sheets and the surfaces in
// them are drawn. Built in are ../tiles, ../glyphs, ../village, ../galaxy and ../circus;
// "pills" is the shell without one, and so is "scenes", which only the glass can
// draw (Theme.liquid). More can lie in ~/.config/isola/looks/<name>/ - they import
// the shell's modules as qs.theme, qs.services, qs.tiles ...
// =============================================================================
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME") + "/.config/isola/looks"
    property var own: []                 // names of the user's looks
    readonly property var builtIn: ["tiles", "glyphs", "village", "galaxy", "circus"]
    readonly property var names: ["pills", "scenes", ...builtIn, ...own]
    readonly property var loaded: ({})   // a plain cache: reading it binds nothing
    property string name: "pills"        // the one in use
    property var bar: null               // Bar.qml: takes the requests of the signs, knows the backends
    property QtObject current: null
    readonly property bool drawn: current !== null
    Binding { target: Theme; property: "skin"; value: root.current?.skin ?? ({}) }
    Binding { target: Theme; property: "night"; value: root.current?.night ?? false }

    function load(look) {
        if (look === "pills" || look === "scenes" || loaded[look]) return loaded[look] ?? null;
        const url = builtIn.includes(look) ? Qt.resolvedUrl("../" + look + "/Look.qml") : "file://" + home + "/" + look + "/Look.qml";
        const c = Qt.createComponent(url);
        if (c.status !== Component.Ready) { console.warn("Look " + look + ": " + c.errorString()); return null; }
        return loaded[look] = c.createObject(root);
    }
    // What it is called; "" for one that cannot be had
    function label(look) { return look === "pills" ? "Isola" : look === "scenes" ? "Scenes" : load(look)?.label ?? ""; }
    // Everything but Isola is one to try out, until its Look.qml says `experimental: false`
    function experimental(look) { return look !== "pills" && (load(look)?.experimental ?? true); }
    // What it can be made of, the best first (bar-style.sh reads the same line of Look.qml)
    function materials(look) { return look === "scenes" ? ["glass"] : load(look)?.materials ?? ["glass", "blur", "solid", "flat"]; }
    // Is it the chosen one? Without glass the scenes are the plain shell
    function on(look) { return Theme.barStyle === look || look === "pills" && Theme.barStyle === "scenes" && Theme.surfaceMode !== "glass"; }
    function use(look) { current = load(look); name = current || look === "scenes" ? look : "pills"; }

    Process {
        running: true
        command: ["sh", "-c", "cd \"$1\" 2>/dev/null && for f in */Look.qml; do [ -e \"$f\" ] && echo \"${f%/*}\"; done; true", "sh", root.home]
        stdout: StdioCollector { onStreamFinished: root.own = text.trim().split("\n").filter(n => /^[a-z0-9-]+$/.test(n) && !root.builtIn.includes(n)) }
    }
}
