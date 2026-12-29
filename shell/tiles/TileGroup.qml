// A row of tiles that belong together. It stands where a pill stands
// otherwise (Bar.qml) and answers to the same names.
import QtQuick
import "../theme"
Item {
    id: group
    default property alias tiles: row.data
    property bool present: true
    property real gap: 7
    property real tall: 52
    readonly property real restWidth: width
    // The tile an island grows out of
    function part(name) { return null; }
    // Where that tile rests, from the left end of the group at rest
    function restX(tile) { return tile.x; }
    implicitWidth: row.width
    implicitHeight: tall
    width: implicitWidth
    height: tall
    visible: present || opacity > 0
    opacity: present ? 1 : 0
    scale: present ? 1 : 0.94
    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    Behavior on scale { Spring { kind: "smooth" } }
    // What the tiles of another look are mounted on (skin.beam)
    Loader { width: row.width; height: group.tall; active: !!Theme.skin.beam && row.width > 0; sourceComponent: Theme.skin.beam ?? null }
    Row { id: row; spacing: group.gap; height: group.tall }
}
