// The desk in small, in a look and a material: the wallpaper, on it the bar, an open island and a
// window. The designs draw themselves (Look.qml, `preview`).
import QtQuick
import "../../theme"
import "../../services"

WallThumb {
    id: desk
    readonly property bool skipGlassMap: true

    property string wall: ""
    property string kind: "pills"
    property string material: "glass"
    readonly property bool plain: kind === "pills"
    readonly property QtObject look: Looks.load(kind)
    readonly property color ink: Theme.lightBase ? "#000000" : "#ffffff"

    radius: 26
    source: wall

    component Pane: MaterialPane { wall: desk.wall; material: desk.material; milky: desk.plain }
    component Ink: Text { color: Qt.alpha(desk.ink, 0.88); font { family: Theme.font; pixelSize: 11; bold: true } }
    component Stroke: Rectangle { height: 6; radius: 3; color: Qt.alpha(desk.ink, 0.55) }

    // The window
    Pane {
        visible: !desk.look?.bare
        x: 48; y: 104
        width: 300; height: 200
        radius: 14
        Column {
            x: 22; y: 22
            spacing: 13
            Repeater { model: [150, 96, 210, 178, 60, 124]; Stroke { required property int modelData; required property int index; width: modelData; opacity: index % 3 === 1 ? 0.5 : 0.85 } }
        }
    }
    // The bar and one of its islands
    Item {
        visible: desk.plain
        anchors.fill: parent
        Pane { x: 14; y: 12; width: 74; height: 24; radius: 12; frameless: true; Ink { anchors.centerIn: parent; text: "1  2  3" } }
        Pane { x: parent.width - width - 14; y: 12; width: 92; height: 24; radius: 12; frameless: true; Ink { anchors.centerIn: parent; text: "󰤨  󰂯  󰒓" } }
        Pane {
            x: parent.width - width - 118; y: 12
            width: 236; height: 148
            radius: 22
            Ink { x: 20; y: 18; text: "TODAY"; font { pixelSize: 9; letterSpacing: 2 } }
            Text { x: 18; y: 30; text: "30"; color: Qt.alpha(desk.ink, 0.92); font { family: Theme.font; pixelSize: 58; weight: Font.ExtraBold; letterSpacing: -3 } }
            Ink { x: 96; y: 46; text: "Wednesday"; font.pixelSize: 18 }
            Stroke { x: 97; y: 76; width: 70 }
            Stroke { x: 20; y: 112; width: 150 }
            Stroke { x: 20; y: 126; width: 104; opacity: 0.6 }
        }
    }
    Rectangle { anchors.fill: parent; visible: desk.look !== null && !desk.look.bare; color: Qt.rgba(0, 0, 0, 0.30) }
    Loader {
        anchors.centerIn: parent
        scale: 3
        sourceComponent: desk.look?.preview ?? null
        onLoaded: item.on = true
    }
}
