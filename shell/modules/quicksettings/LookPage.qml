// Detail page: how everything looks. Drawn previews for the surface, the
// design (services/Looks.qml), the theme, the CRT filter and the
// contrast of opaque surfaces (LookTile), then the display: scale (whole desktop, like GNOME's setting), rounded corners
// and HDR. State comes from the watched state files; the scripts set it.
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
    // For the card that leads here: "Blur · Dark · 125 %"
    readonly property string summary: [
        Theme.surfaceMode.charAt(0).toUpperCase() + Theme.surfaceMode.slice(1),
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

    PageHeader { title: "Appearance"; onBack: page.back() }

    Eyebrow { Layout.leftMargin: 6; text: "SURFACE" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: ["glass", "blur", "solid", "flat"]
            LookTile {
                required property string modelData
                kind: modelData
                label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                on: Theme.surfaceMode === modelData
                onClicked: page.pickSurface(modelData)
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 12
        spacing: 8
        Eyebrow { Layout.fillWidth: true; Layout.leftMargin: 6; text: "DESIGN" }
        // What a design acts out on the desk (Stage.qml)
        HeaderChip {
            visible: !!Looks.current?.stage
            label: "󰁨 Effects"
            on: Theme.effects
            onClicked: page.run("toggle-effects.sh", Theme.effects ? "off" : "on")
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
            model: page.current ? Looks.names : []
            LookTile {
                required property string modelData
                kind: modelData
                look: Looks.load(modelData)
                visible: modelData === "pills" || look !== null
                label: look?.label ?? "Pills"
                on: Theme.barStyle === modelData
                onClicked: page.run("bar-style.sh", modelData)
            }
        }
    }

    // Five equal tiles under three headings
    GridLayout {
        id: five
        readonly property real cell: (page.width - 36 - 4 * columnSpacing) / 5
        Layout.fillWidth: true
        Layout.topMargin: 12
        columns: 5
        columnSpacing: 8
        rowSpacing: 10
        Eyebrow { Layout.columnSpan: 2; Layout.leftMargin: 6; Layout.maximumWidth: 2 * five.cell; text: "THEME" }
        Eyebrow { Layout.leftMargin: 6; Layout.maximumWidth: five.cell - 6; text: "FILTER" }
        Eyebrow { Layout.columnSpan: 2; Layout.leftMargin: 6; Layout.maximumWidth: 2 * five.cell; text: "CONTRAST"; opacity: Theme.translucent ? 0.5 : 1 }

        LookTile { Layout.minimumWidth: five.cell; Layout.maximumWidth: five.cell; kind: "dark";  label: "Dark";  on: !Theme.lightScheme; onClicked: page.pickTheme("dark") }
        LookTile { Layout.minimumWidth: five.cell; Layout.maximumWidth: five.cell; kind: "light"; label: "Light"; on: Theme.lightScheme;  onClicked: page.pickTheme("light") }
        // The CRT pass over the whole screen, keeping the theme's colors
        LookTile { Layout.minimumWidth: five.cell; Layout.maximumWidth: five.cell;
            kind: "crt"; label: "CRT"
            on: Theme.crtFilter
            onClicked: page.run("toggle-crt.sh", Theme.crtFilter ? "off" : "on")
        }
        // Opaque surfaces only: glass and blur always take the theme tint
        LookTile { Layout.minimumWidth: five.cell; Layout.maximumWidth: five.cell;
            kind: "tinted"; label: "Tinted"
            dimmed: Theme.translucent
            on: !Theme.translucent && !Theme.highContrast
            onClicked: if (Theme.highContrast) page.run("toggle-contrast.sh")
        }
        LookTile { Layout.minimumWidth: five.cell; Layout.maximumWidth: five.cell;
            kind: "pure"; label: "Pure"
            dimmed: Theme.translucent
            on: !Theme.translucent && Theme.highContrast
            onClicked: if (!Theme.highContrast) page.run("toggle-contrast.sh")
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 12
        spacing: 8
        Eyebrow { Layout.fillWidth: true; Layout.leftMargin: 6; text: "DISPLAY" }
        HeaderChip {
            label: "󰘇 Corners"
            on: Theme.screenCorners
            onClicked: page.run("toggle-corners.sh", Theme.screenCorners ? "off" : "on")
        }
        HeaderChip {
            label: "󰃠 HDR"
            on: page.hdr
            onClicked: {
                page.hdr = !page.hdr;   // optimistic
                page.run("toggle-hdr.sh", page.hdr ? "on" : "off");
            }
        }
    }
    SegmentedPill {
        color: Theme.card
        Layout.fillWidth: true
        options: page.scales
        current: page.displayScale
        onPicked: key => {
            page.displayScale = key;    // optimistic
            Quickshell.execDetached([Theme.scripts + "/display-scale.sh", "set", key]);
        }
    }
}
