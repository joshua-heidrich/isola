// A choice of the Appearance page, drawn: the wallpaper in small and on it the look, or a
// window of the material. Its name stands below, that of the chosen one in
// a filled capsule, as the active workspace is.
//   a look       a bar and an open island; Scenes a large figure; the others draw
//                themselves (Look.qml, `preview`)
//   a material   glass and blur show what is behind, solid has a frame, flat has none
import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../liquid"
import ".."

Item {
    id: lt

    property string kind: "pills"
    property QtObject look: null         // a look of the shell (services/Looks.qml)
    property bool milky: true            // glass is milk
    property string label: ""
    property string note: ""             // a word below the name
    property bool noted: false           // some of the row have one: room for it
    property string wall: ""
    property bool on: false
    readonly property alias hovered: area.containsMouse
    signal clicked()

    readonly property color ink: Theme.lightBase ? "#000000" : "#ffffff"

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: noted ? 132 : 116
    scale: area.pressed ? 0.95 : 1
    Behavior on scale { Spring { kind: "press" } }

    WallThumb {
        id: thumb
        width: parent.width
        height: 84
        radius: Theme.slab(16)
        source: lt.wall

        component Capsule: MaterialPane { wall: lt.wall; y: 9; height: 10; radius: 5 }
        component Lines: Column {
            spacing: 5
            Rectangle { width: 40; height: 4; radius: 2; color: Qt.alpha(lt.ink, 0.80) }
            Rectangle { width: 27; height: 4; radius: 2; color: Qt.alpha(lt.ink, 0.50) }
        }

        // Isola: the bar, and one of its islands open
        Item {
            visible: lt.kind === "pills"
            anchors.fill: parent
            Capsule { x: 9; width: 24 }
            Capsule { x: parent.width - width - 9; width: 30 }
            MaterialPane {
                wall: lt.wall
                x: Math.round((parent.width - width) / 2); y: 9
                width: 62; height: 46; radius: 12
                Lines { x: 11; y: 14 }
            }
        }
        // Scenes: no pane, one large figure on the open desk
        Text {
            visible: lt.kind === "scenes"
            anchors.centerIn: parent
            text: "30"
            color: Qt.rgba(1, 1, 1, 0.82)
            font { family: Theme.font; pixelSize: 58; weight: Font.ExtraBold; letterSpacing: -4 }
        }
        Rectangle { anchors.fill: parent; visible: lt.look !== null; color: Qt.rgba(0, 0, 0, 0.42) }
        Loader {
            anchors.centerIn: parent
            scale: 0.8
            sourceComponent: lt.look?.preview ?? null
            onLoaded: item.on = Qt.binding(() => lt.on)
        }

        // Materials
        MaterialPane {
            visible: ["glass", "blur", "solid", "flat"].includes(lt.kind)
            wall: lt.wall
            material: lt.kind
            milky: lt.milky
            x: Math.round((parent.width - width) / 2); y: 15
            width: 88; height: 54
            Lines { x: 13; y: 14 }
        }
        HoverGlow { onAccent: true; onPicture: true; reach: 90 }
    }
    Plate {
        id: mark
        anchors.centerIn: name
        width: lt.on ? Math.min(name.implicitWidth + 28, lt.width) : height
        height: 26
        radius: Theme.pill
        color: Theme.fill
        opacity: lt.on ? 1 : 0
        visible: opacity > 0
        Behavior on width { Spring { kind: "pop" } }
        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        Underline { host: mark; tone: Theme.accent; reach: 0.34 * mark.width }
    }
    Text {
        id: name
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(104 - height / 2)
        text: lt.label
        color: lt.on ? Theme.accentFg : Theme.textDim
        Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.fontCaption - 1; bold: true }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 118 }
        text: lt.note
        color: Theme.textDim
        font { family: Theme.font; pixelSize: 11 }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (!lt.on) lt.clicked()
    }
}
