// =============================================================================
// A text or sign that gives way to its successor: the two fade over.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: morph

    property string text: ""
    property color color: Theme.text
    property font font
    property int ms: 560
    property string _old: ""
    property string _shown: ""           // empty until it stands there: nothing to give way yet
    property real t: 1
    readonly property bool moving: t < 1
    readonly property real leave: Math.min(1, t / 0.45)
    readonly property real come: Math.max(0, (t - 0.18) / 0.82)
    readonly property real eased: 1 - Math.pow(1 - come, 3)
    readonly property int fine: font.pixelSize >= 60 ? Text.VeryHighRenderTypeQuality : Text.DefaultRenderTypeQuality

    implicitWidth: now.implicitWidth
    implicitHeight: now.implicitHeight

    Text {
        font: morph.font; color: morph.color
        renderTypeQuality: morph.fine
        visible: morph.moving
        text: morph._old
        opacity: (1 - morph.leave) * (1 - morph.leave)
        scale: 1 - 0.10 * morph.leave
    }
    Text {
        id: now
        font: morph.font; color: morph.color
        renderTypeQuality: morph.fine
        text: morph.text
        opacity: morph.eased
        scale: 0.90 + 0.10 * morph.eased
    }
    onTextChanged: {
        if (_shown !== "" && _shown !== text && visible) { _old = _shown; run.restart(); }
        if (_shown !== "") _shown = text;
    }
    Component.onCompleted: _shown = text || " "
    NumberAnimation { id: run; target: morph; property: "t"; from: 0; to: 1; duration: morph.ms }
}
