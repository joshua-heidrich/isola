// The wallpaper in small, to draw on: with a window or a bar on it, it shows what a choice looks like.
import QtQuick
import Quickshell.Widgets
import "../../theme"

ClippingRectangle {
    id: thumb

    property string source: ""
    default property alias over: top.data

    color: Theme.themeBg
    Image {
        anchors.fill: parent
        source: thumb.source !== "" ? "file://" + thumb.source : ""
        sourceSize.width: thumb.width > 300 ? 1000 : 320
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
    }
    Item { id: top; anchors.fill: parent }
}
