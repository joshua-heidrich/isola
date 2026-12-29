// One thing that happens on the stage. Everything in it is a function of `t`,
// which runs from 0 to 1 in `ms`; then it is over and gone.
import QtQuick
Item {
    id: act
    property var scene: null
    property real ms: 1500
    property real t: 0
    property real seed: Math.random()
    signal over()
    anchors.fill: parent
    // A slow first frame delays an act, it never skips the beginning
    FrameAnimation {
        running: true
        onTriggered: {
            if (act.scene && act.scene.hold >= 0) { act.t = act.scene.hold; return; }
            act.t = Math.min(1, act.t + Math.min(frameTime, 0.034) * 1000 / act.ms);
            if (act.t >= 1) { stop(); act.over(); }
        }
    }
    // How far between two moments, 0..1
    function span(a, b) { return Math.max(0, Math.min(1, (t - a) / (b - a))); }
    // In between a and b, soft at both ends of `soft` length
    function during(a, b, soft) { return Math.min(span(a, a + soft), 1 - span(b - soft, b)); }
    function out(k) { return 1 - Math.pow(1 - k, 3); }
    function inn(k) { return k * k * k; }
    function both(k) { return k < 0.5 ? 4 * k * k * k : 1 - Math.pow(2 - 2 * k, 3) / 2; }
    function back(k) { const c = 1.9; return 1 + (c + 1) * Math.pow(k - 1, 3) + c * Math.pow(k - 1, 2); }
    function bounce(k) { return k < 0.36 ? 7.5625 * k * k : k < 0.73 ? 7.5625 * (k - 0.545) * (k - 0.545) + 0.75 : k < 0.91 ? 7.5625 * (k - 0.818) * (k - 0.818) + 0.9375 : 7.5625 * (k - 0.955) * (k - 0.955) + 0.984; }
    // The same number for the same i, all through the act
    function rnd(i) { const s = Math.sin((i + 1) * 127.1 + seed * 311.7) * 43758.5453; return s - Math.floor(s); }
    function pick(list, i) { return list[Math.floor(rnd(i) * list.length) % list.length]; }
}
