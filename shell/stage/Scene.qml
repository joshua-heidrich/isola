// What a look does on the desk (`stage` in a Look.qml). It gets told what
// happens and plays acts:
//   opened(rect, app)   a window is there       closed(rect)    it is gone
//   switched(way)       workspace, 1 or -1      noticed()       a notification
//   passed()            now and then            finished()      the system is up to date
import QtQuick
Item {
    id: scene
    anchors.fill: parent
    property string wallpaper: ""
    property int playing: 0              // the window is there while this is not 0
    property real hold: -1               // for pictures: every act stands still at this moment
    property var place: null             // the same as a function of (pill, part)
    // At most `most` of a kind at once: who opens ten windows wants ten windows
    property var count: ({})
    function play(kind, part, props, most) {
        if ((count[kind] ?? 0) >= (most ?? 1)) return null;
        const a = part.createObject(scene, Object.assign({ scene: scene }, props));
        if (!a) { console.warn("stage: " + part.errorString()); return null; }
        count[kind] = (count[kind] ?? 0) + 1; playing++;
        a.over.connect(() => { count[kind]--; playing--; a.destroy(); });
        return a;
    }
    function spot(pill, part) { const r = place ? place(pill, part) : null; return r && r.width > 0 ? Qt.point(r.x + r.width / 2, r.y + r.height / 2) : Qt.point(width / 2, 38); }
    function opened(rect, app) {}
    function closed(rect) {}
    function switched(way) {}
    function noticed() {}
    function passed() {}
    function finished() {}
    // Kept ready, so a Wall is there with the first frame
    Image { visible: false; source: scene.wallpaper; asynchronous: true; sourceSize.width: 2560 }
}
