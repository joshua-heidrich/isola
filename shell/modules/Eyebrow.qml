// =============================================================================
// Eyebrow label: small, bold, tracked-out caps above a block of content
// ("CAPTURE", "WEATHER", "CONVERSATION"). `accent` colors it with the
// accent instead of the dim ink; both animate.
// =============================================================================
import QtQuick
import "../theme"

Text {
    property bool accent: false

    color: accent ? Theme.accent : Theme.textDim
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true; letterSpacing: 3 }
}
