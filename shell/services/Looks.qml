pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"

// =============================================================================
// Sukashi has one look and one material, milk glass. Others can be added: whatever
// lies in ~/.config/isola/looks is offered in Quick Settings > Appearance, and
// without anything there the page does not speak of looks at all.
//   <name>/Look.qml                  a look: its bar, its fonts and colors (Theme.skin),
//                                    how islands, sheets and the surfaces in them are
//                                    drawn, or scenes it shows in their place
//   materials/<name>/material.json   a material for shell and windows (Theme.material),
//                                    with the optics in material.lua (hypr/surfaces.lua)
// They import the shell's modules as qs.theme, qs.services, qs.modules, qs.liquid ...
// "pills" is the shell without a look. docs/desktop.md, "Looks"
// =============================================================================
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME") + "/.config/isola/looks"
    property var own: []                 // names of the looks that were added
    property var ownMaterials: ({})      // name -> what its material.json says
    readonly property var names: ["pills", ...own]
    readonly property var loaded: ({})   // a plain cache: reading it binds nothing
    property string name: "pills"        // the one in use
    property var bar: null               // Bar.qml: takes the requests of the signs, knows the backends
    property QtObject current: null
    readonly property bool drawn: current !== null
    Binding { target: Theme; property: "drawn"; value: root.drawn }
    Binding { target: Theme; property: "skin"; value: root.current?.skin ?? ({}) }
    Binding { target: Theme; property: "night"; value: root.current?.night ?? false }

    function load(look) {
        if (look === "pills" || loaded[look]) return loaded[look] ?? null;
        const c = Qt.createComponent("file://" + home + "/" + look + "/Look.qml");
        if (c.status !== Component.Ready) { console.warn("Look " + look + ": " + c.errorString()); return null; }
        return loaded[look] = c.createObject(root);
    }
    // What it is called; "" for one that cannot be had
    function label(look) { return look === "pills" ? "Sukashi" : load(look)?.label ?? ""; }
    // What is added is one to try out, until its Look.qml says `experimental: false`
    function experimental(look) { return look !== "pills" && (load(look)?.experimental ?? true); }
    // What it can be made of, the best first (bar-style.sh reads the same line of Look.qml)
    function materials(look) {
        const all = ["glass", ...Object.keys(ownMaterials)];
        return (load(look)?.materials ?? all).filter(m => all.includes(m));
    }
    function materialName(m, look) { return m !== "glass" ? ownMaterials[m]?.label ?? m : look === "pills" ? "Milk glass" : "Clear glass"; }
    function on(look) { return name === look; }
    // What it shows in place of an island or a sheet: a file, or "" (SceneLoader.qml)
    function scene(of) { return String(current?.scenes?.[of] ?? ""); }
    function use(look) { current = load(look); name = current ? look : "pills"; }

    Process {
        running: true
        command: ["sh", "-c", `cd "$1" 2>/dev/null || exit 0
            for f in */Look.qml; do [ -e "$f" ] && echo "look \${f%/*}"; done
            for f in materials/*/material.json; do [ -e "$f" ] && n=\${f%/*} && echo "material \${n#*/} $(tr '\\n' ' ' < "$f")"; done; true`, "sh", root.home]
        stdout: StdioCollector {
            onStreamFinished: {
                const looks = [], materials = {};
                for (const line of text.trim().split("\n")) {
                    const [, kind, name, rest] = line.match(/^(look|material) ([a-z0-9-]+) ?(.*)$/) ?? [];
                    if (kind === "look" && name !== "pills") looks.push(name);
                    if (kind === "material" && name !== "glass") try { materials[name] = JSON.parse(rest); } catch (e) { console.warn("Material " + name + ": " + e); }
                }
                root.ownMaterials = materials; root.own = looks;
            }
        }
    }
}
