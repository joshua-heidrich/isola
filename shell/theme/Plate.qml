// A surface in an island or a sheet: card, button, disc, track. By itself a
// plain rectangle; a look (Theme.skin) can shade it and draw something on it:
//   skin.shade(color, plate) -> [top, bottom]
//   skin.trim                -> Component, laid over the fill, under the content
import QtQuick
Rectangle {
    id: plate
    // Content classes shared with profile.frag. The default suits ordinary
    // controls, including nested selections, sliders and action buttons.
    enum Content { Control, PairedRows, Caption, Reading, Plot, RowLabel, Dense }
    // A selected colour can be in flight on either edge of a hover.
    property bool glassSelected: false
    property int glassRole: Plate.Control
    property string kind: ""        // sunk: a recess (track, text field) | fill: the filled part of a track
    // For looks whose surfaces carry their icon themselves, large and cut by the
    // edge (skin.glyphic, drawn by the trim)
    property string emblem: ""
    property string emblemAt: "right"   // left center right
    property real emblemLit: 0          // 1: switched on
    property bool near: false           // the pointer is on it
    readonly property bool disc: Math.abs(width - height) < 3 && radius >= height / 2 - 1
    // 1: a state in the accent (or a warning), 0: a quiet surface
    readonly property real strong: Math.max(0, Math.min(1, (color.a - 0.35) / 0.5))
    readonly property var tones: Theme.skin.shade ? Theme.skin.shade(color, plate) : null
    gradient: tones ? shades : null
    Gradient { id: shades
        GradientStop { position: 0; color: plate.tones?.[0] ?? "transparent" }
        GradientStop { position: 1; color: plate.tones?.[1] ?? "transparent" }
    }
    Loader {
        anchors.fill: parent
        active: !!Theme.skin.trim
        sourceComponent: Theme.skin.trim ?? null
        onLoaded: item.plate = plate
    }
}
