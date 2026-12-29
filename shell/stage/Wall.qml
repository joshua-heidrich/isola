// A piece of the wallpaper: covers what is not there yet. One pixel larger on
// every side, so no hairline of the window shows at a fractional scale.
import QtQuick
Item {
    id: wall
    property var scene
    property point at: Qt.point(x, y)    // where it is on the screen
    Item {
        anchors { fill: parent; margins: -1 }
        clip: true
        Image { x: 1 - wall.at.x; y: 1 - wall.at.y; width: wall.scene?.width ?? 0; height: wall.scene?.height ?? 0; source: wall.scene?.wallpaper ?? ""; sourceSize.width: 2560; fillMode: Image.PreserveAspectCrop }
    }
}
