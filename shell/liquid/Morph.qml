// =============================================================================
// A text or sign that melts into its successor instead of being swapped. In the
// other looks it is just a Text that fades over.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: morph

    property string text: ""
    property color color: Theme.text
    property font font
    property int ms: 420
    property string _old: ""
    property real t: 1
    readonly property bool moving: t < 1

    implicitWidth: now.implicitWidth
    implicitHeight: now.implicitHeight

    // Room for what swells over the edge
    Item {
        anchors { fill: parent; margins: -12 }
        layer.enabled: Theme.liquid && morph.moving
        layer.effect: Melt { radius: Math.min(12, 0.24 * morph.font.pixelSize); amount: Math.sin(Math.PI * morph.t) }
        Text { x: 12; y: 12; text: morph._old; font: morph.font; color: morph.color; opacity: 1 - morph.t; visible: morph.moving }
        Text { id: now; x: 12; y: 12; text: morph.text; font: morph.font; color: morph.color; opacity: morph.t }
    }
    property string _shown: text
    onTextChanged: {
        if (_shown !== "" && visible) { _old = _shown; run.restart(); }
        _shown = text;
    }
    NumberAnimation { id: run; target: morph; property: "t"; from: 0; to: 1; duration: morph.ms; easing.type: Easing.InOutSine }
}
