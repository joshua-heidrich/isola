// =============================================================================
// Glass look: type. All of it is a body of glass (liquid-glass/matter.frag), so
// it is heavier than type on paper, and large type stands closer together.
// `dim` is the same glass, thinner and clearer: what is secondary or off.
// =============================================================================
import QtQuick
import "../theme"

Text {
    property real size: 28
    property bool dim: false
    property color tone: Theme.text
    color: dim ? Qt.rgba(tone.r, tone.g, tone.b, Theme.iceA) : tone
    Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font {
        family: Theme.font
        pixelSize: size
        weight: size >= 40 ? Font.ExtraBold : Font.Bold
        letterSpacing: size >= 200 ? -0.06 * size : size >= 60 ? -0.045 * size : size >= 32 ? -0.025 * size : 0
    }
    // Outlines from a larger master where they are seen
    renderType: Text.QtRendering
    renderTypeQuality: size >= 60 ? Text.VeryHighRenderTypeQuality : Text.DefaultRenderTypeQuality
}
