// What the villagers do on the desk.
import QtQuick
import "../stage"
Scene {
    id: scene
    function opened(rect, app) { play("window", build, { at: rect }, 2); }
    function closed(rect) { play("window", ruin, { at: rect }, 2); }
    function switched(way) { play("way", charge, { way: way }); }
    function noticed() { play("post", letter, { to: spot("center", "notifications") }); }
    function passed() { play("haul", haul, { to: spot("load") }); }
    function finished() { play("feast", feast, {}); }
    Component { id: build; Build {} }
    Component { id: ruin; Ruin {} }
    Component { id: charge; Charge {} }
    Component { id: letter; Letter {} }
    Component { id: haul; Haul {} }
    Component { id: feast; Feast {} }
}
