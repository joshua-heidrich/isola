// =============================================================================
// Password scene: type, and the sites turn past. The chosen one stands large with
// its account beside it; its key comes with a click or Enter, the account with
// the right button or Shift+Enter, Tab shows it. While the clipboard holds a
// password a thread at the bottom runs dry.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel
    readonly property real side: 0.075 * w

    Flight {
        id: hero
        x: s.side - 10; y: 160
        width: key.implicitWidth; height: key.implicitHeight
        Morph {
            id: key
            text: s.d.copiedId >= 0 ? "󰄬" : s.d.status === "locked" ? "󰌾" : "󰌆"
            color: s.d.copiedId >= 0 ? Theme.accent : Theme.text
            font { family: Theme.font; pixelSize: 150; weight: Font.Bold }
        }
    }
    Rise {
        x: s.side + 190; y: 186; width: s.w - 2 * s.side - 190; height: 144
        depth: 1.6
        Ask {
            id: ask
            anchors.fill: parent
            size: 112
            hint: "Passwords"
            ghost: s.d.current?.host ?? ""
            text: s.d.query
            onEdited: t => { s.d.setQuery(t); list.currentIndex = 0; }
            Connections { target: s.d; function onQueryChanged() { if (ask.text !== s.d.query) ask.text = s.d.query; } }
            onKeyed: ev => {
                if (ev.key === Qt.Key_Down) list.incrementCurrentIndex();
                else if (ev.key === Qt.Key_Up) list.decrementCurrentIndex();
                else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) s.d.copy(ev.modifiers & Qt.ShiftModifier ? "user" : "password");
                else if (ev.key === Qt.Key_Tab) s.d.toggleReveal();
                else return;
                ev.accepted = true;
            }
        }
    }
    Rise {
        present: s.d.status === ""
        x: s.side + 190; y: 350; width: s.w - 2 * s.side - 190; height: s.h - 350
        depth: 0.9
        Wheel {
            id: list
            anchors.fill: parent
            model: s.d.results
            title: m => m.host
            sub: m => m.id === s.d.copiedId ? (s.d.copiedKind === "user" ? "account copied" : "copied") : m.id === s.d.revealId ? s.d.revealText : m.user
            tone: m => m.id === s.d.copiedId ? Theme.accent : Theme.text
            onCurrentIndexChanged: { s.d.revealId = -1; s.d.revealText = ""; }
            onPicked: (e, b) => { if (b === Qt.MiddleButton) s.d.toggleReveal(); else s.d.copy(b === Qt.RightButton ? "user" : "password"); }
            Component.onCompleted: s.d.stageList = list
            Component.onDestruction: if (s.d) s.d.stageList = null
        }
    }
    Rise {
        present: s.d.status === "locked" || s.d.status === "error" || s.d.status === "" && s.d.results.values.length === 0
        x: s.side + 190; y: 560; width: 1600; height: 100
        Word { size: 72; dim: true; text: s.d.status === "locked" ? "The keyring is locked" : s.d.status === "error" ? "Chrome's passwords cannot be read" : "Nothing like that" }
    }
    Rise {
        present: s.d.drain > 0
        x: s.side; y: s.h - 130; width: s.w - 2 * s.side; height: 60
        Rectangle { width: parent.width * s.d.drain; height: 12; radius: 6; color: Theme.accent }
    }
}
