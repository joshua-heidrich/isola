// Milk: a line that says something else crosses over: the old one leaves upward, the new one rises in.
// Any other look just has the new text.
import QtQuick
import "../theme"

Item {
    id: cross

    property string text: ""
    property color color: Theme.text
    property font font
    property real way: 10               // px
    property string before: ""
    property real step: 1

    implicitWidth: now.implicitWidth
    implicitHeight: now.implicitHeight
    onTextChanged: {
        const old = now.text;
        if (old === text) return;
        now.text = text;
        if (!Theme.milk || !visible || old === "") return;
        before = old; run.restart();
    }
    Component.onCompleted: now.text = text

    NumberAnimation { id: run; target: cross; property: "step"; from: 0; to: 1; duration: 260 }
    // One goes before the other comes: type on type cannot be read
    readonly property real gone: Math.min(1, step / 0.35)
    readonly property real come: Math.max(0, Math.min(1, (step - 0.3) / 0.7))
    Text {
        visible: cross.gone < 1
        text: cross.before
        color: cross.color; font: cross.font
        opacity: 1 - cross.gone
        y: -cross.way * cross.gone * cross.gone
    }
    Text {
        id: now
        visible: opacity > 0
        color: cross.color; font: cross.font
        opacity: 1 - Math.pow(1 - cross.come, 2)
        y: cross.way * Math.pow(1 - cross.come, 3)
    }
}
