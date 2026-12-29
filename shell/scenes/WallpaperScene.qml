// =============================================================================
// Wallpaper scene: the pictures pass by as lenses, the one in the middle as large
// as the desk is high. Its name stands under it; Enter or a click makes it the
// desk. L or Space changes between the still and the moving one.
// =============================================================================
import QtQuick
import Quickshell.Widgets
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner
    readonly property var wall: d.walls[path.currentIndex] ?? null
    function pick(i) {
        if (i !== path.currentIndex) { path.currentIndex = i; return; }
        d.apply(s.wall);
    }

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Escape) s.panel.close();
        else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab) path.decrementCurrentIndex();
        else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Down || ev.key === Qt.Key_Tab) path.incrementCurrentIndex();
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) d.apply(s.wall);
        else if (ev.key === Qt.Key_L || ev.key === Qt.Key_Space) d.wantsLive = !d.wantsLive;
        else return;
        ev.accepted = true;
    }

    Rise {
        x: 0; y: 150; width: s.w; height: 1130
        depth: 1.2
        PathView {
            id: path
            readonly property real big: 1000
            anchors.fill: parent
            model: s.d.walls
            pathItemCount: Math.min(7, count)
            preferredHighlightBegin: 0.5; preferredHighlightEnd: 0.5
            highlightRangeMode: PathView.StrictlyEnforceRange
            highlightMoveDuration: 520
            snapMode: PathView.SnapToItem
            flickDeceleration: 900
            Component.onCompleted: {
                const i = s.d.walls.findIndex(x => s.d.isCurrent(x));
                if (i >= 0) { highlightMoveDuration = 0; currentIndex = i; highlightMoveDuration = 520; }
            }
            path: Path {
                startX: -0.16 * s.w; startY: 565
                PathAttribute { name: "size"; value: 0.22 }
                PathLine { x: 0.17 * s.w; y: 565 }
                PathAttribute { name: "size"; value: 0.40 }
                PathPercent { value: 0.32 }
                PathLine { x: 0.5 * s.w; y: 565 }
                PathAttribute { name: "size"; value: 1 }
                PathPercent { value: 0.5 }
                PathLine { x: 0.83 * s.w; y: 565 }
                PathAttribute { name: "size"; value: 0.40 }
                PathPercent { value: 0.68 }
                PathLine { x: 1.16 * s.w; y: 565 }
                PathAttribute { name: "size"; value: 0.22 }
                PathPercent { value: 1 }
            }
            delegate: Item {
                id: lens
                required property var modelData
                required property int index
                readonly property real size: PathView.size ?? 0.4
                readonly property bool chosen: PathView.isCurrentItem
                width: path.big; height: path.big
                scale: size
                visible: PathView.onPath
                Item {
                    id: body
                    anchors.fill: parent
                    ClippingRectangle {
                        anchors { fill: parent; margins: 34 }
                        radius: width / 2
                        color: "transparent"
                        opacity: Theme.objectA
                        Image {
                            anchors.fill: parent
                            source: s.d.thumbsReady ? "file://" + s.d.thumbsDir + "/" + s.d.fileName(lens.modelData.still || lens.modelData.live) + ".jpg" : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; mipmap: true
                        }
                        Loader {
                            anchors.fill: parent
                            active: lens.modelData.live !== "" && lens.chosen && s.d.wantsLive && s.d.previewsReady
                            sourceComponent: AnimatedImage {
                                source: "file://" + s.d.thumbsDir + "/" + s.d.fileName(lens.modelData.live) + ".gif"
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true; cache: false
                            }
                        }
                    }
                    Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 24; color: s.d.isCurrent(lens.modelData) ? Theme.accent : Theme.text } }
                }
                Touch { of: body; room: 0; near: lens.chosen ? 1.02 : 1.06; onClicked: s.pick(lens.index) }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property real sum: 0
            onWheel: ev => {
                sum += ev.angleDelta.y || ev.angleDelta.x;
                if (Math.abs(sum) < 100) return;
                if (sum < 0) path.incrementCurrentIndex(); else path.decrementCurrentIndex();
                sum = 0;
            }
        }
    }
    Flight {
        id: hero
        x: (s.w - width) / 2; y: 1318
        width: name.implicitWidth; height: name.implicitHeight
        Morph { id: name; text: s.wall ? s.d.prettyName(s.wall.name) : "No pictures"; color: Theme.text; font { family: Theme.font; pixelSize: 120; weight: Font.ExtraBold; letterSpacing: -5 } }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1496; width: under.width; height: 60
        Row {
            id: under
            spacing: 56
            Word { text: s.wall && s.d.isCurrent(s.wall) ? "on the desk now" : (path.currentIndex + 1) + " of " + path.count; size: 40; dim: true }
            Repeater {
                model: s.wall && s.wall.live !== "" ? ["Still", "Live"] : []
                Item {
                    id: way
                    required property string modelData
                    required property int index
                    width: wayName.implicitWidth; height: 56
                    Word { id: wayName; text: way.modelData; size: 40; dim: s.d.wantsLive !== (way.index === 1) }
                    Touch { of: wayName; onClicked: s.d.wantsLive = way.index === 1 }
                }
            }
        }
    }
}
