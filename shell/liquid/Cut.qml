// =============================================================================
// Glass without the compositor (lock and login screen): takes the place of the
// item `of` and draws it cut from glass (cut.frag), over `desk`, a texture of
// what lies behind in `field`, with mipmaps. Goes next to `of`, which needs a margin for the
// shadow:
//   Cut { of: row; desk: wallpaperTexture; field: screen; body: 14 }
// =============================================================================
import QtQuick

ShaderEffect {
    id: cut

    required property Item of
    property var desk
    property Item field
    property color tone: "white"
    property real body: 10              // half a stroke, px
    property bool dark: false           // the light scheme: dark glass from a less bright picture on
    property point shift: Qt.point(0, 0)     // where the parent lies in `field`

    x: of.x; y: of.y; width: of.width; height: of.height
    readonly property var source: ShaderEffectSource { sourceItem: cut.of; hideSource: true; smooth: true; mipmap: true }
    readonly property var behind: desk
    readonly property size size: Qt.size(width, height)
    readonly property real light: dark ? 1 : 0
    readonly property vector4d place: Qt.vector4d((x + shift.x) / field.width, (y + shift.y) / field.height, width / field.width, height / field.height)
    fragmentShader: Qt.resolvedUrl("cut.frag.qsb")
}
