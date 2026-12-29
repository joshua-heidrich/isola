// =============================================================================
// Glass look: what moves is liquid. As a layer effect it melts whatever it
// lies on by `amount` (0 sharp, 1 drops) - see melt.frag. Only switch the layer
// on while something moves:
//   layer.enabled: Theme.liquid && melt > 0
//   layer.effect: Melt { amount: item.melt }
// =============================================================================
import QtQuick

ShaderEffect {
    property var source
    property real amount: 0
    property real radius: 11
    readonly property size size: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("melt.frag.qsb")
}
