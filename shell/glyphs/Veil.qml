// What lies between the wallpaper and the glyphs: a shade from the top edge
// that thins out to nothing, so they stay legible on any picture, and the
// shine behind the sign under the pointer. A surface of its own below the
// windows, because Hyprland lays glass under the bar's surface wherever that
// is denser than a tenth.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "../tiles"
import "../tiles/Tones.js" as Tones
PanelWindow {
    id: veil
    property real shown: 1
    WlrLayershell.namespace: "isola-veil"
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true }
    implicitHeight: 190
    color: "transparent"
    mask: Region {}
    readonly property color shade: { const c = Tones.lch(Theme.accent); return Theme.lightBase ? Tones.rgb(0.97, 0.02, c.h) : Tones.rgb(0.10, 0.03, c.h); }
    function g(a) { return Tones.alpha(shade, a * (Theme.lightBase ? 0.86 : 0.74)); }
    Rectangle {
        anchors.fill: parent
        opacity: veil.shown
        // An S-curve in steps, so it starts and ends without an edge
        gradient: Gradient {
            GradientStop { position: 0; color: veil.g(1) }
            GradientStop { position: 0.16; color: veil.g(0.95) }
            GradientStop { position: 0.32; color: veil.g(0.78) }
            GradientStop { position: 0.48; color: veil.g(0.5) }
            GradientStop { position: 0.64; color: veil.g(0.23) }
            GradientStop { position: 0.82; color: veil.g(0.05) }
            GradientStop { position: 1; color: veil.g(0) }
        }
    }
    Item {
        x: BarLight.x; y: 38
        opacity: veil.shown * Math.min(1, BarLight.strength)
        visible: opacity > 0
        Glow { r: BarLight.reach * 1.25; color: BarLight.color; core: Theme.lightBase ? 0.34 : 0.30 + 0.25 * BarLight.pulse }
        Glow { r: BarLight.reach * (0.7 + 0.25 * BarLight.pulse); color: BarLight.color; core: Theme.lightBase ? 0.2 : 0.18 }
    }
}
