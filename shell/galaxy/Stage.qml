// What happens on the desk out in space.
import QtQuick
import "../stage"
Scene {
    id: scene
    property int turn: 0                 // one kind, then the other
    function opened(rect, app) { play("window", turn++ % 3 === 2 ? jump : welding, { at: rect }, 2); }
    function closed(rect) { play("window", turn++ % 2 ? hole : boom, { at: rect }, 2); }
    function switched(way) { play("way", warp, { way: way }); }
    function noticed() { play("post", visit, { to: spot("center", "notifications") }); }
    function passed() { play("haul", convoy, { to: spot("load"), dome: spot("health") }); }
    function finished() { play("feast", nova, {}); }
    Component { id: welding; Print {} }
    Component { id: jump; Jump {} }
    Component { id: boom; Boom {} }
    Component { id: hole; Hole {} }
    Component { id: warp; Warp {} }
    Component { id: visit; Visit {} }
    Component { id: convoy; Convoy {} }
    Component { id: nova; Nova {} }
}
