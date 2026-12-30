// =============================================================================
// Milk: how something comes and goes. What is half there cannot be read by the
// material (a picture at half its strength is type to it, theme/Theme.qml), so
// nothing with a picture in it fades by opacity. It is painted at full strength
// all the time, and this mark in the corner of the surface says how far it is:
// red the milk, green what is on it, blue the pictures (liquid-glass/Milk.cpp).
//
// A sheet comes in order: the milk runs out from the place that called it, and close
// behind it what is on it, rising a few px. It goes the other way round, quicker, back
// to that place. Both start from wherever it is. The right half of the mark says where
// that place is, and whether there is milk under it already: then it does not begin with the desk.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: arrival

    property bool open: false
    property real milk: 0
    property real words: 0
    property real pictures: 1
    property real lift: 1               // 1: still below its place, 0: there

    width: 8; height: 8
    antialiasing: false
    color: Qt.rgba(milk, words, pictures, 1)
    visible: Theme.milk && (milk < 1 || words < 1 || pictures < 1)
    property point from: Qt.point(0.5, 0.5)
    Component.onCompleted: { from = Scenes.from; Scenes.pictures = 1; }
    property bool onto: false           // another sheet is under it
    property bool counted: false
    function count(on) { if (counted !== on) { counted = on; Scenes.sheets += on ? 1 : -1; } }
    Component.onDestruction: count(false)
    readonly property bool kept: Scenes.handing
    onKeptChanged: if (!kept && !open && milk > 0 && !go.running) dry.start()
    onMilkChanged: if (milk === 1 && open) Scenes.handing = false
    NumberAnimation { id: dry; target: arrival; property: "milk"; to: 0; duration: 140; easing.type: Easing.InOutQuad }
    Rectangle { x: 4; width: 4; height: 8; antialiasing: false; color: Qt.rgba(arrival.from.x, arrival.from.y, arrival.onto ? 0.5 : 1, 1) }

    onPicturesChanged: Scenes.pictures = pictures

    // Pages change on a sheet that stays: type and chips fade in the shell, pictures here, those of both pages
    // together: the new page may only begin when next to nothing is left of the old ones (30 ms: ControlSheet.qml, QsPage.qml)
    function turn() { if (Theme.milk && words === 1) leaf.restart(); }
    SequentialAnimation {
        id: leaf
        NumberAnimation { target: arrival; property: "pictures"; to: 0; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: arrival; property: "pictures"; to: 1; duration: 170; easing.type: Easing.OutQuad }
    }

    onOpenChanged: {
        count(open);
        if (milk === 0 || !open) onto = Scenes.sheets > (open ? 1 : 0) || open && Scenes.handing;
        if (open) { go.stop(); dry.stop(); come.start(); } else { come.stop(); go.start(); }
    }

    ParallelAnimation {
        id: come
        NumberAnimation { target: arrival; property: "milk"; to: 1; duration: 210; easing.type: Easing.OutQuad }
        SequentialAnimation {
            PauseAnimation { duration: arrival.milk < 0.7 ? 60 : 0 }
            ParallelAnimation {
                NumberAnimation { target: arrival; property: "words"; to: 1; duration: 230; easing.type: Easing.OutQuad }
                Spring { target: arrival; property: "lift"; to: 0; kind: "sheet" }
            }
        }
    }
    ParallelAnimation {
        id: go
        NumberAnimation { target: arrival; property: "words"; to: 0; duration: 100; easing.type: Easing.OutQuad }
        NumberAnimation { target: arrival; property: "lift"; to: 0.6; duration: 110; easing.type: Easing.InQuad }
        SequentialAnimation {
            PauseAnimation { duration: 45 }
            ScriptAction { script: if (!Scenes.handing) dry.start() }
        }
    }
}
