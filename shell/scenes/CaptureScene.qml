// =============================================================================
// Capture scene: a lens. It grows out of the bar to the middle of the desk, and a
// click on it takes the picture; red glass in it means it will record. Left what
// it takes, right how much of the screen and how well.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel
    readonly property bool film: d.mode === "record"
    readonly property real gap: 0.055 * w

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) d.start();
        else if (ev.key === Qt.Key_Tab) d.mode = film ? "shot" : "record";
        else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Right) d.scope = d.scope === "full" ? "region" : "full";
        else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Down) d.quality = d.quality === "source" ? "compressed" : "source";
        else if (ev.key === Qt.Key_Escape) d.close();
        else return;
        ev.accepted = true;
    }

    Flight {
        id: hero
        x: (s.w - width) / 2; y: 460
        width: 760; height: 760
        Item {
            id: lens
            anchors.fill: parent
            Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 58; color: Theme.text } }
            Rectangle {
                anchors.centerIn: parent
                width: s.film ? 330 : 500; height: width
                radius: s.film ? 96 : width / 2
                color: s.film ? Theme.danger : Theme.text
                Behavior on width { Spring { kind: "glide" } }
                Behavior on radius { Spring { kind: "glide" } }
                Behavior on color { ColorAnimation { duration: 320 } }
            }
        }
        Touch { of: lens; near: 1.035; room: 0; onClicked: s.d.start() }
    }

    component Choice: Rise {
        id: choice
        property string word
        property bool on: false
        property real size: 104
        property bool toRight: false
        signal clicked()
        width: 0.27 * s.w; height: 1.36 * size
        Item {
            id: body
            anchors.fill: parent
            transformOrigin: choice.toRight ? Item.Right : Item.Left
            Word {
                anchors { verticalCenter: parent.verticalCenter; right: choice.toRight ? parent.right : undefined }
                text: choice.word; size: choice.size; dim: !choice.on
                transformOrigin: choice.toRight ? Item.Right : Item.Left
                scale: choice.on ? 1 : 0.8
                Behavior on scale { Spring { kind: "glide" } }
            }
        }
        Touch { of: body; near: 1.04; room: 0; onClicked: choice.clicked() }
    }
    Column {
        x: hero.x - s.gap - 0.27 * s.w; anchors.verticalCenter: hero.verticalCenter
        spacing: 24
        Choice { toRight: true; word: "Photo"; on: !s.film; size: 130; onClicked: s.d.mode = "shot" }
        Choice { toRight: true; word: "Film"; on: s.film; size: 130; onClicked: s.d.mode = "record" }
    }
    Column {
        x: hero.x + hero.width + s.gap; anchors.verticalCenter: hero.verticalCenter
        spacing: 10
        Choice { word: "Everything"; on: s.d.scope === "full"; onClicked: s.d.scope = "full" }
        Choice { word: "A part"; on: s.d.scope === "region"; onClicked: s.d.scope = "region" }
        Item { width: 1; height: 56 }
        Choice { word: "Small file"; size: 62; on: s.d.quality === "compressed"; onClicked: s.d.quality = "compressed" }
        Choice { word: "Source quality"; size: 62; on: s.d.quality === "source"; onClicked: s.d.quality = "source" }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1330; width: note.implicitWidth; height: 50
        depth: 0.5
        Word { id: note; text: s.d.summary; size: 34; dim: true }
    }
}
