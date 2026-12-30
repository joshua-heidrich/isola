// =============================================================================
// Milk: how something comes and goes. What is half there cannot be read by the
// material (a picture at half its strength is type to it, theme/Theme.qml), so
// nothing with a picture in it fades by opacity. It is painted at full strength
// all the time, and this mark in the corner of the surface says how far it is:
// red the milk, green what is on it, blue the pictures (liquid-glass/Milk.cpp).
//
// A sheet comes in order: first and fast the milk, then what is on it, rising a
// few px. It goes the other way round, quicker. Both start from wherever it is.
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

    onOpenChanged: if (open) { go.stop(); come.start(); } else { come.stop(); go.start(); }

    ParallelAnimation {
        id: come
        NumberAnimation { target: arrival; property: "milk"; to: 1; duration: 85; easing.type: Easing.OutQuad }
        SequentialAnimation {
            PauseAnimation { duration: arrival.milk < 0.7 ? 65 : 0 }
            ParallelAnimation {
                NumberAnimation { target: arrival; property: "words"; to: 1; duration: 150; easing.type: Easing.OutQuad }
                Spring { target: arrival; property: "lift"; to: 0; kind: "sheet" }
            }
        }
    }
    ParallelAnimation {
        id: go
        NumberAnimation { target: arrival; property: "words"; to: 0; duration: 85; easing.type: Easing.OutQuad }
        NumberAnimation { target: arrival; property: "lift"; to: 0.6; duration: 110; easing.type: Easing.InQuad }
        SequentialAnimation {
            PauseAnimation { duration: 65 }
            NumberAnimation { target: arrival; property: "milk"; to: 0; duration: 95; easing.type: Easing.InOutQuad }
        }
    }
}
