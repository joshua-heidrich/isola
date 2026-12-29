// A layer of a tile's scene. `depth` > 0 lies in front and moves with the
// pointer, < 0 behind and moves against it.
import QtQuick
Item {
    id: l
    property real depth: 0
    property Item tile: { let p = parent; while (p && p.px === undefined) p = p.parent; return p; }
    width: tile?.width ?? 0
    height: tile?.height ?? 0
    transform: Translate { x: (l.tile?.px ?? 0) * l.depth * 2.4; y: (l.tile?.py ?? 0) * l.depth * 1.6 }
}
