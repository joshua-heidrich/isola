// The wallpaper in small, to draw on: with a window or a bar on it, it shows what a choice looks like.
import QtQuick
import QtQuick.Effects
import "../../theme"

Item {
    id: thumb

    property string source: ""
    property real radius: 0
    default property alias over: top.data

    // (cut by a mask: a clipping rectangle has steps in its corners, plain to see on light milk)
    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: shape
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
    Rectangle { id: shape; anchors.fill: parent; radius: thumb.radius; visible: false; layer.enabled: true }

    Rectangle { anchors.fill: parent; color: Theme.themeBg }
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
