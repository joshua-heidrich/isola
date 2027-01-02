// Milk: one of the ways to leave, a sign in its color. In the dark the sign itself is the window,
// and under the pointer the disc behind it. In the light a yellow or orange sign would have to be
// brown to be seen: there the disc is the window from the start, and the sign ink on it.
import QtQuick
import "../theme"

Rectangle {
    id: exit
    readonly property int glassRole: Plate.Control

    property string action: ""
    property string icon: ""
    property bool hot: false            // under the pointer, or chosen by key
    property real share: 0.56           // how much of the disc the sign takes

    width: 66; height: width
    radius: width / 2
    color: Theme.lightBase || hot ? Theme.exitDisc(action) : Theme.chip
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    // Every sign as large as the others, however the font drew it
    TextMetrics { id: size; font { family: Theme.font; pixelSize: 200; weight: Font.ExtraBold } text: exit.icon }
    InkText {
        anchors.centerIn: parent
        text: exit.icon
        // (it keeps its color on the disc: the material inks it there)
        color: Theme.exitSign(exit.action)
        font { weight: Font.ExtraBold; pixelSize: Math.round(exit.width * exit.share * 200 / Math.max(1, size.tightBoundingRect.height, size.tightBoundingRect.width)) }
    }
}
