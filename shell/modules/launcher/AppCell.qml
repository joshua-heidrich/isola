// =============================================================================
// Icon-grid cell of the launcher: app icon over its name, on a
// lit field while it is the current cell (pointer or arrow keys). Shared by the plain icon grid and
// the grid by category. The owner sizes it and supplies the DesktopEntry.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../theme"
import ".."

Item {
    id: cell

    property var entry: null       // DesktopEntry
    property bool current: false
    property bool glides: false    // Milk: the mark is that of the grid (Glide.qml)
    signal hoverEntered()
    signal activated()

    HoverField { selection: true; active: cell.current && !(Theme.milk && cell.glides); anchors.margins: 5; radius: Theme.corner(16); reach: 110; visible: !Theme.liquid }

    HoverHandler { onHoveredChanged: if (hovered) cell.hoverEntered() }
    TapHandler { onTapped: cell.activated() }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 20
        spacing: Theme.liquid ? 14 : 8

        Image {
            Layout.alignment: Qt.AlignHCenter
            // Glass: poured from glass in its own colors; the current one comes closer
            opacity: Theme.liquid ? Theme.objectA : 1
            readonly property int side: Theme.liquid ? 84 : 52
            scale: Theme.liquid && cell.current ? 1.14 : 1
            Behavior on scale { Spring { kind: "pop" } }
            Layout.preferredWidth: side
            Layout.preferredHeight: side
            sourceSize.width: 2 * side
            sourceSize.height: 2 * side
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            source: cell.entry?.icon
                ? Quickshell.iconPath(cell.entry.icon, "application-x-executable")
                : ""
        }
        Text {
            Layout.fillWidth: true
            text: cell.entry?.name ?? ""
            color: cell.current ? Theme.text : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.islandFontSize - 5 }
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            maximumLineCount: 1
        }
    }
}
