// =============================================================================
// Password scene of the polkit agent: who asks in large type, the lock beside it
// and the password as beads of glass. A stray click refuses nothing.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"

Scene {
    id: s
    readonly property var d: panel.owner

    Flight {
        x: (s.w - width) / 2; y: 270
        width: lock.implicitWidth; height: lock.implicitHeight
        Morph {
            id: lock
            text: s.d.phase === "unlocking" ? "󰌿" : s.d.forUpdate ? "󰏔" : "󰌾"
            color: s.d.phase === "unlocking" ? Theme.accent : Theme.text
            font { family: Theme.font; pixelSize: 400; weight: Font.Bold }
        }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 830; width: 0.8 * s.w; height: 150
        depth: 1.6
        Word { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: s.d.title; size: 116 }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1000; width: 0.56 * s.w; height: 110
        depth: 0.8
        Word {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1.15
            text: s.d.forUpdate ? "The update runs in the background and becomes active with the next restart." : s.d.message
            size: 38; dim: true
        }
    }
    Rise {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1200; width: 0.8 * s.w; height: 210
        Beads { id: beads; width: parent.width; prompt: s.d; size: 52 }
    }
    Rise {
        present: !s.d.forUpdate
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1560; width: id2.implicitWidth; height: 40
        depth: 0.5
        Word { id: id2; text: s.d.actionId; size: 26; dim: true }
    }
    function takeFocus() { beads.takeFocus(); }
}
