// =============================================================================
// Glass look: a part of a scene. It appears when the light from the scene's
// origin reaches it, small first, and grows while it glides the last bit into
// place. It leaves with all the others at once.
// Takes the size of what is in it, or the one it is given.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: rise

    property real depth: 1              // how near it is: moves with the pointer
    property int wait: -1               // ms, instead of the way of the light
    property bool present: true         // comes and goes by itself in an open scene
    readonly property Item scene: { let p = parent; while (p && !p.isScene) p = p.parent; return p; }
    readonly property bool wanted: (scene?.open ?? false) && present

    property real body: 0
    property real way: 0
    property real dx: 0
    property real dy: 0
    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height
    opacity: body
    visible: body > 0.004
    transform: [
        Scale { origin { x: rise.width / 2; y: rise.height / 2 } xScale: 0.76 + 0.24 * rise.way; yScale: xScale },
        Translate {
            x: rise.dx * (1 - rise.way) - (rise.scene?.px ?? 0) * 9 * rise.depth
            y: rise.dy * (1 - rise.way) - (rise.scene?.py ?? 0) * 6 * rise.depth
        }
    ]

    function play() {
        leave.stop(); come.stop();
        if (!scene) return;     // (called a moment later: it may be gone by then)
        const at = rise.mapToItem(scene.stage, width / 2, height / 2);
        const x = at.x - scene.origin.x, y = at.y - scene.origin.y, far = Math.max(1, Math.hypot(x, y));
        dx = -x / far * 70; dy = -y / far * 70;
        hold.duration = wait >= 0 ? wait : scene.settled ? 0 : Math.max((Date.now() - Scenes.closed < 300 ? 0 : 150) + Math.min(150, far / 16), passed(at));
        come.start();
    }
    // ms until the main figure has flown by, if its way leads over this place
    function passed(at) {
        const f = scene.hero;
        if (!f || f === rise) return 0;
        const o = scene.origin, hx = f.home.x + f.width / 2, hy = f.home.y + f.height / 2, r = 0.55 * f.height;
        const left = Math.min(o.x, hx - f.width / 2), right = Math.max(o.x, hx + f.width / 2);
        if (at.x + width / 2 < left || at.x - width / 2 > right || at.y - height / 2 > Math.max(o.y, hy) + r) return 0;
        const edge = hx < o.x ? at.x - width / 2 : at.x + width / 2;
        return 80 + f.late + 270 * Math.max(0, Math.min(1, (edge - o.x) / ((hx - o.x) || 1)));
    }
    // Its place is known one turn later. (A timer goes with it. What callLater() was given still comes when
    // it has been taken apart, and finds no functions any more)
    Timer { id: soon; interval: 0; onTriggered: rise.play() }
    onWantedChanged: if (wanted) soon.restart(); else { soon.stop(); come.stop(); leave.start(); }
    Component.onCompleted: if (wanted) soon.restart()

    SequentialAnimation {
        id: come
        PauseAnimation { id: hold }
        ParallelAnimation {
            NumberAnimation { target: rise; property: "body"; to: 1; duration: 130; easing.type: Easing.OutQuad }
            Spring { target: rise; property: "way"; to: 1; kind: "glide" }
        }
    }
    ParallelAnimation {
        id: leave
        NumberAnimation { target: rise; property: "body"; to: 0; duration: 190; easing.type: Easing.InQuad }
        NumberAnimation { target: rise; property: "way"; to: 0.5; duration: 200; easing.type: Easing.InQuad }
    }
}
