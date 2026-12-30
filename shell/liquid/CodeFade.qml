// Milk: `layer.effect` of a group that fades and may hold pictures (codefade.frag)
import QtQuick

ShaderEffect {
    property var source
    property real strength: 1
    property real least: 0
    fragmentShader: Qt.resolvedUrl("codefade.frag.qsb")
}
