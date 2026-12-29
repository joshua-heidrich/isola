// What the circus does on the desk. Far too much.
import QtQuick
import "../stage"
Scene {
    id: scene
    property int come: Math.floor(Math.random() * 3)
    property int go: Math.floor(Math.random() * 3)
    function opened(rect, app) { play("window", [shot, trick, premiere][come++ % 3], { at: rect }, 2); }
    function closed(rect) { play("window", [squash, balloon, sawn][go++ % 3], { at: rect }, 2); }
    function switched(way) { play("way", parade, { way: way }); }
    function noticed() { play("post", punch, { to: spot("center", "notifications") }); }
    function passed() { play("haul", tightrope, { to: spot("center", "calendar") }); }
    function finished() { play("feast", finale, {}); }
    Component { id: shot; Shot {} }
    Component { id: trick; Trick {} }
    Component { id: premiere; Premiere {} }
    Component { id: squash; Squash {} }
    Component { id: balloon; Balloon {} }
    Component { id: sawn; Sawn {} }
    Component { id: parade; Parade {} }
    Component { id: punch; Punch {} }
    Component { id: tightrope; Tightrope {} }
    Component { id: finale; Finale {} }
}
