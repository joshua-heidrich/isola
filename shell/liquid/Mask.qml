// =============================================================================
// Glass look: cuts a layer (mask.frag). A Rectangle with a large radius is a
// polygon, and glass shows every one of its corners: pictures are round by this
//   layer { enabled: true; effect: Mask { circle: 1 } }
// and threads run out at their ends: Mask { ends: 300 }
// =============================================================================
import QtQuick

ShaderEffect {
    property var source
    property real circle: 0              // 1: a circle
    property real ends: 0
    property real sharp: 1
    readonly property size size: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("mask.frag.qsb")
}
