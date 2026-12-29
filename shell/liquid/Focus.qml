// =============================================================================
// Glass look: the desk steps back. One number for the whole window: 1 takes
// everything behind it out of focus, alike everywhere, so that what floats in
// front can be read without a panel. It is a mark in the first pixels of the
// window that the glass reads and never shows (liquid-glass/matter.frag).
// Lies in the top left corner of a window that covers the screen.
// =============================================================================
import QtQuick
import "../theme"

Rectangle {
    property real amount: 0
    width: 4
    height: 4
    color: "#ff00ff"
    opacity: amount
    visible: Theme.liquid && amount > 0
}
