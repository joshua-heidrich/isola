// A line one pixel high, on whatever fraction of one it lies: spread over two it would be a different one in every row
import QtQuick
import Quickshell
import "../theme"

Rectangle {
    id: line
    // How many pixels a unit is here (a sheet has a scale of its own)
    property real grain: 1
    function measure() { grain = (line.QsWindow.window?.devicePixelRatio ?? 1) * Math.max(0.1, line.mapToItem(null, 0, 1).y - line.mapToItem(null, 0, 0).y); }
    Component.onCompleted: measure()
    onWidthChanged: measure()
    onVisibleChanged: if (visible) measure()
    height: 1.01 / grain
    antialiasing: false
    color: Theme.trace(Theme.text, 0.05)
}
