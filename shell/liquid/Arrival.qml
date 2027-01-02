// =============================================================================
// Milk: how something comes and goes. What is half there cannot be read by the
// material (a picture at half its strength is type to it, theme/Theme.qml), so
// nothing with a picture in it fades by opacity. It is painted at full strength
// all the time, and this mark in the corner of the surface says how far it is:
// red the milk, green what is on it, blue the pictures (liquid-glass/Milk.cpp).
//
// A sheet fades in and out as one, and what is on it comes from a little in front of its
// place, evenly on all sides (`near`). It goes the same way, quicker. Both start from wherever it is.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    id: arrival

    property bool open: false
    property real milk: 0
    property real words: 0
    property real pictures: 1
    property real near: front           // how large it is: a little in front of its place, 1: there
    readonly property real front: 1.035

    width: 8; height: 8
    antialiasing: false
    color: Qt.rgba(milk, words, pictures, 1)
    property rect glassBox: Qt.rect(0, 0, 0, 0)
    property real glassStrength: 1
    property var glassRoots: []
    visible: Theme.milk && (map.count > 0 || milk < 1 || words < 1 || pictures < 1 || glassBox.width > 0 && glassStrength > 0)
    GlassRegion { id: region; box: arrival.glassBox; strength: arrival.glassStrength }
    GlassMap { id: map; roots: arrival.glassRoots; visible: count > 0 }
    Component.onCompleted: Scenes.pictures = 1
    readonly property bool kept: Scenes.handing
    onKeptChanged: if (!kept && !open && milk > 0 && !go.running) dry.start()
    onMilkChanged: if (milk === 1 && open) Scenes.handing = false
    NumberAnimation { id: dry; target: arrival; property: "milk"; to: 0; duration: 170; easing.type: Easing.InOutSine }

    onPicturesChanged: Scenes.pictures = pictures

    // Pages change on a sheet that stays: type and chips fade in the shell, pictures here, those of both pages
    // together: the new page may only begin when next to nothing is left of the old ones (30 ms: ControlSheet.qml, QsPage.qml)
    function turn() { if (Theme.milk && words === 1) leaf.restart(); }
    SequentialAnimation {
        id: leaf
        NumberAnimation { target: arrival; property: "pictures"; to: 0; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: arrival; property: "pictures"; to: 1; duration: 170; easing.type: Easing.OutQuad }
    }

    property int time: 290
    onOpenChanged: {
        // (from sheet to sheet: the one is nearly gone when the other can be read, and the milk is never empty)
        const next = Scenes.handing;
        if (open) { go.stop(); dry.stop(); wait.duration = next ? 40 : 0; time = next ? 230 : 290; come.start(); }
        else { come.stop(); time = next ? 130 : 185; go.start(); }
    }

    SequentialAnimation {
        id: come
        PauseAnimation { id: wait }
        ParallelAnimation {
            NumberAnimation { target: arrival; property: "milk"; to: 1; duration: arrival.time; easing.type: Easing.InOutSine }
            NumberAnimation { target: arrival; property: "words"; to: 1; duration: arrival.time; easing.type: Easing.InOutSine }
            NumberAnimation { target: arrival; property: "near"; to: 1; duration: arrival.time; easing.type: Easing.OutCubic }
        }
    }
    ParallelAnimation {
        id: go
        NumberAnimation { target: arrival; property: "words"; to: 0; duration: arrival.time; easing.type: Easing.InOutSine }
        NumberAnimation { target: arrival; property: "near"; to: arrival.front; duration: arrival.time; easing.type: Easing.InQuad }
        SequentialAnimation {
            PauseAnimation { duration: 15 }
            ScriptAction { script: if (!Scenes.handing) dry.start() }
        }
    }
}
