// =============================================================================
// Scroll position for a Flickable, macOS-style: a thin pill without a track,
// shown only when there is something to scroll. It stays faint at rest, gets
// stronger while the content moves and widens under the pointer. Drag it to
// scroll; a click beside it pages towards the click.
//
// Place it next to the flickable, not inside (a Flickable's children scroll):
//   ScrollPill { flickable: body; anchors { top: body.top; bottom: body.bottom; left: body.right } }
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: bar

    required property Flickable flickable
    readonly property real range: Math.max(0, flickable.contentHeight + flickable.bottomMargin - flickable.height)
    // Position 0..1 of the content, independent of where the content starts
    readonly property real pos: range > 0 ? Math.min(1, Math.max(0, (flickable.contentY - flickable.originY) / range)) : 0
    readonly property bool hot: area.containsMouse || area.pressed
    // Strong while scrolling and a moment after (wheel scrolls do not set `moving`)
    readonly property bool busy: flickable.moving || settle.running

    implicitWidth: 18
    visible: range > 1

    Timer { id: settle; interval: 900 }
    Connections {
        target: bar.flickable
        function onContentYChanged() { settle.restart(); }
    }

    function scrollTo(p) {
        bar.flickable.contentY = bar.flickable.originY + Math.min(1, Math.max(0, p)) * bar.range;
    }

    // Paging animates; dragging follows the pointer directly
    Spring {
        id: page
        kind: "smooth"
        target: bar.flickable
        property: "contentY"
    }

    Rectangle {
        id: thumb
        readonly property real travel: bar.height - height
        anchors.horizontalCenter: parent.horizontalCenter
        width: bar.hot ? 10 : 6
        Behavior on width { Spring { kind: "press" } }
        height: Math.max(72, bar.height * bar.flickable.height / Math.max(1, bar.flickable.contentHeight))
        y: travel * bar.pos
        radius: width / 2
        color: Theme.text
        opacity: area.pressed ? 0.6 : bar.hot ? 0.45 : bar.busy ? 0.34 : 0.2
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        property real grab: -1     // pointer offset inside the thumb while dragging

        onPressed: mouse => {
            if (mouse.y >= thumb.y && mouse.y <= thumb.y + thumb.height) {
                grab = mouse.y - thumb.y;
            } else {
                // Page towards the click, like a click on a macOS track
                grab = -1;
                const step = bar.flickable.height * 0.9 / Math.max(1, bar.range);
                page.stop();
                page.to = bar.flickable.originY
                    + Math.min(1, Math.max(0, bar.pos + (mouse.y < thumb.y ? -step : step))) * bar.range;
                page.start();
            }
        }
        onPositionChanged: mouse => {
            if (pressed && grab >= 0 && thumb.travel > 0)
                bar.scrollTo((mouse.y - grab) / thumb.travel);
        }
        onReleased: grab = -1
        // The wheel over the pill scrolls too
        onWheel: wheel => {
            const d = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y;
            bar.scrollTo(bar.pos - d / Math.max(1, bar.range));
        }
    }
}
