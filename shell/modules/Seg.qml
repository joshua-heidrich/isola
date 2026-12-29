// =============================================================================
// One segment of a GroupPill: bold text, optional fill (`segBg`, e.g. the
// active workspace), the hover light is the GroupPill's (Hotspot). Colors and width animate.
// =============================================================================
import QtQuick
import "../theme"
import "./bar"

Rectangle {
    id: seg

    property alias text: segLabel.text
    property color fg: Theme.text
    property color segBg: "transparent"
    // false: the segment keeps the selected geometry (segBg) but leaves
    // painting the fill to its GroupPill's gliding capsule
    property bool paintFill: true
    // false when the owner drives `fg` frame by frame (the gliding capsule
    // inverts the label exactly where it covers it)
    property bool fgAnimated: true
    readonly property real labelWidth: segLabel.implicitWidth
    readonly property alias hovered: segArea.containsMouse
    readonly property alias hotspot: segArea
    property bool clickable: true
    signal clicked()

    radius: 999
    color: seg.paintFill ? seg.segBg : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    implicitHeight: segLabel.implicitHeight + 20
    // Filled (selected) segments get extra padding so their fill reads
    // as a proper cap - at the pill edges it reaches the border exactly
    implicitWidth: segLabel.implicitWidth + 32 + (seg.segBg.a > 0 ? 16 : 0)
    Behavior on implicitWidth { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
    anchors.verticalCenter: parent.verticalCenter

    Text {
        id: segLabel
        anchors.centerIn: parent
        color: seg.fg
        Behavior on color { enabled: seg.fgAnimated; ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        font.pixelSize: Theme.fontSize + 1
        font.family: Theme.font
        font.bold: true
    }

    Hotspot {
        id: segArea
        enabled: seg.clickable
        onClicked: seg.clicked()
    }
}
