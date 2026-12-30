// Detail page: how everything looks. First what the shell is (its look, services/Looks.qml),
// then only what that look leaves open: its material, its colors; last the screen itself: scale
// (whole desktop, like GNOME's setting), HDR, rounded corners, the CRT filter. State comes from
// the watched state files; the scripts set it.
// HDR and scale end up in the one monitor rule (monitor_apply in lib.sh).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../services"
import ".."

QsPage {
    id: page

    signal back()

    property string displayScale: ""
    property bool hdr: false
    property string wall: ""             // the wallpaper, for the previews
    signal nightlight()
    readonly property var materials: Looks.materials(Looks.name)
    readonly property string lookName: Looks.label(Looks.name)
    // What the pointer is on, for the big preview
    property string peekKind: ""
    property string peekMaterial: ""
    function materialName(m, look) {
        return ({ glass: (look ?? Looks.name) === "pills" ? "Milk glass" : "Clear glass", blur: "Frosted", solid: "Solid", flat: "Flat" })[m];
    }
    // For the card that leads here: "Milk glass · Dark · 125 %"
    readonly property string summary: [
        Theme.liquid ? "Glass" : materialName(Theme.surfaceMode),     // (Scenes: there is only one, and little room)
        Theme.lightScheme ? "Light" : "Dark",
        scales.find(s => s.key === displayScale)?.label ?? ""
    ].filter(s => s !== "").join("  ·  ")

    // Clean divisors of 3840x2160 only - anything else gives a fractional
    // logical resolution
    readonly property var scales: [
        { key: "1.0", label: "100 %" }, { key: "1.25", label: "125 %" },
        { key: "1.333333", label: "133 %" }, { key: "1.5", label: "150 %" }
    ]

    function run(script, arg) { Quickshell.execDetached([Theme.scripts + "/" + script, ...(arg ? [arg] : [])]); }
    function pickSurface(mode) { if (Theme.surfaceMode !== mode) run("surface-set.sh", mode); }
    function pickTheme(scheme) { if (Theme.colorScheme !== scheme) run("toggle-theme.sh", scheme); }

    FileView {
        path: Theme.stateDir + "/hdr"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: page.hdr = text().trim() === "on"
        onLoadFailed: {}
    }
    FileView {
        path: Theme.stateDir + "/display-scale"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: page.displayScale = text().trim()
        onLoadFailed: page.displayScale = ""
    }

    FileView {
        path: Theme.stateDir + "/wallpaper"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: page.wall = text().trim()
        onLoadFailed: {}
    }

    PageHeader { visible: !Theme.milk; title: "Appearance"; onBack: page.back() }

    component Group: Eyebrow {
        Layout.leftMargin: 6
        Layout.topMargin: Theme.milk ? 0 : 12
        Layout.bottomMargin: Theme.milk ? 0 : 2
        Layout.preferredHeight: Theme.milk ? 28 : implicitHeight
        verticalAlignment: Text.AlignVCenter
    }
    component Bar: SegmentedPill { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 56; color: Theme.card }
    component Four: GridLayout { Layout.fillWidth: true; columns: 4; columnSpacing: 12; rowSpacing: 14; uniformCellWidths: true }

    // ---- What the shell is ----
    Group { text: "LOOK" }
    Four {
        Repeater {
            model: page.held ? Looks.names : []
            LookTile {
                required property string modelData
                kind: modelData
                wall: page.wall
                look: Looks.load(modelData)
                visible: label !== ""
                label: Looks.label(modelData)
                noted: true; note: Looks.experimental(modelData) ? "Experimental" : ""
                on: Looks.on(modelData)
                onHoveredChanged: page.peekKind = hovered ? modelData : page.peekKind === modelData ? "" : page.peekKind
                onClicked: page.run("bar-style.sh", modelData)
            }
        }
        // (the last row keeps the width of the others)
        Repeater {
            model: page.held ? (4 - Looks.names.filter(n => Looks.label(n) !== "").length % 4) % 4 : 0
            Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
        }
    }

    // ---- What it is made of ----
    // (what does not apply is not there, but its room is: nothing below it moves)
    Group { opacity: page.materials.length > 1 ? 1 : 0; text: "MATERIAL" }
    Four {
        Layout.preferredHeight: 116
        Repeater {
            model: page.materials.length > 1 ? page.materials : []
            LookTile {
                required property string modelData
                kind: modelData
                wall: page.wall
                milky: Looks.name === "pills"
                label: page.materialName(modelData)
                on: Theme.surfaceMode === modelData
                onHoveredChanged: page.peekMaterial = hovered ? modelData : page.peekMaterial === modelData ? "" : page.peekMaterial
                onClicked: page.pickSurface(modelData)
            }
        }
    }

    // ---- Its colors, as far as the look and the material leave a choice ----
    Group { opacity: colors.any ? 1 : 0; text: "COLORS" }
    RowLayout {
        id: colors
        readonly property bool any: !Theme.night || !Theme.translucent || !!Looks.current?.stage
        Layout.preferredHeight: 56
        Layout.fillWidth: true
        spacing: 12
        Bar {
            visible: !Theme.night
            options: [{ key: "dark", label: "Dark", icon: "󰖔" }, { key: "light", label: "Light", icon: "󰖙" }]
            current: Theme.lightScheme ? "light" : "dark"
            onPicked: key => page.pickTheme(key)
        }
        // The pure base, or the wallpaper's tint of it
        Bar {
            visible: !Theme.translucent
            options: [{ key: "pure", label: "Pure" }, { key: "tinted", label: "Tinted" }]
            current: Theme.highContrast ? "pure" : "tinted"
            onPicked: page.run("toggle-contrast.sh")
        }
        // What a look acts out on the desk (Stage.qml)
        Bar {
            visible: !!Looks.current?.stage
            options: [{ key: "on", label: "Acts" }, { key: "off", label: "Still" }]
            current: Theme.effects ? "on" : "off"
            onPicked: key => page.run("toggle-effects.sh", key)
        }
    }

    // ---- The screen under it ----
    Group { text: "SCREEN" }
    Bar {
        options: page.scales
        current: page.displayScale
        onPicked: key => {
            page.displayScale = key;    // optimistic
            Quickshell.execDetached([Theme.scripts + "/display-scale.sh", "set", key]);
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        uniformCellSizes: true
        ToggleTile {
            icon: "󰃠"; label: "HDR"
            on: page.hdr
            onClicked: {
                page.hdr = !page.hdr;   // optimistic
                page.run("toggle-hdr.sh", page.hdr ? "on" : "off");
            }
        }
        ToggleTile { icon: "󰘇"; label: "Corners"; on: Theme.screenCorners; onClicked: page.run("toggle-corners.sh", Theme.screenCorners ? "off" : "on") }
        // The CRT pass over the whole screen, keeping the theme's colors
        ToggleTile { icon: "󰍹"; label: "CRT"; on: Theme.crtFilter; onClicked: page.run("toggle-crt.sh", Theme.crtFilter ? "off" : "on") }
        ToggleTile { icon: "󰔎"; label: "Night light"; tone: Theme.says(Theme.warm); on: SystemState.nightlightOn; onClicked: page.nightlight() }
    }
}
