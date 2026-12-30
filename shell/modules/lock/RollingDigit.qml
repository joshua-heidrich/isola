// =============================================================================
// One character of the lock screen clock. When it changes, the old glyph
// lifts away and fades while the new one rises in on the pop spring - like
// Apple's numeric text transition. The font is monospaced, so the slot keeps
// its width and nothing around it shifts.
// =============================================================================
import QtQuick
import "../../theme"

Item {
    id: digit

    property string text: ""
    property font font
    property color color: Theme.text
    property bool still: false          // it only steps

    // How far a glyph travels on a change
    readonly property real rise: font.pixelSize * 0.22
    property string _prev: ""

    implicitWidth: metrics.advanceWidth("0") + font.letterSpacing
    implicitHeight: metrics.height

    FontMetrics { id: metrics; font: digit.font }

    Text {
        id: outgoing
        opacity: 0
        font: digit.font
        color: digit.color
        renderType: Text.CurveRendering     // exact at any size
    }
    Text {
        id: incoming
        text: digit.text
        font: digit.font
        color: digit.color
        renderType: Text.CurveRendering     // exact at any size
    }

    onTextChanged: {
        if (_prev === "" || _prev === text || still) { _prev = text; return; }
        outgoing.text = _prev;
        _prev = text;
        roll.restart();
    }
    Component.onCompleted: _prev = text

    ParallelAnimation {
        id: roll
        Spring { target: outgoing; property: "y"; from: 0; to: -digit.rise; kind: "smooth" }
        NumberAnimation { target: outgoing; property: "opacity"; from: 1; to: 0; duration: 160; easing.type: Easing.OutCubic }
        Spring { target: incoming; property: "y"; from: digit.rise; to: 0; kind: "pop" }
        NumberAnimation { target: incoming; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
    }
}
