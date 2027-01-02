// Extra entries beside the arrival mark. Each four-pixel column describes
// one visible surface. Only send them to a renderer which reserves the strip.
import QtQuick
import "../theme"
import "../services"

Item {
    id: table
    property var roots: []
    property bool island: false
    readonly property bool supported: Theme.milk && Settings.values.glassRegions === true
    readonly property int count: Math.min(63, boxes.length)

    // Discover the controls separately from measuring them. Sliding a thumb
    // or scrolling a list must not require another walk through all the text.
    function collect(item, result) {
        if (!item || !item.visible || item.skipGlassMap) return;
        if (item.glassRole !== undefined) result.push(item);
        for (const child of item.children) collect(child, result);
    }
    readonly property var surfaces: {
        const items = [];
        if (supported) for (const root of roots) collect(root, items);
        return items;
    }

    // mapToItem includes transforms, but does not notify when an ancestor
    // moves. Follow layout, flickable content and the sheet's arrival scale.
    function mapped(item, w) {
        for (let p = item; p; p = p.parent) {
            if (!p.visible || p.opacity <= 0 || p.scale <= 0) return null;
            if (!isFinite(p.x + p.y + p.width + p.height)) return null;
            if (p.clip && p !== item) {
                const b = item.mapToItem(p, 0, 0, w, item.height);
                if (b.y >= p.height || b.x >= p.width || b.y + b.height <= 0 || b.x + b.width <= 0) return null;
            }
        }
        return item.mapToItem(null, 0, 0, w, item.height);
    }
    readonly property var boxes: {
        const result = [];
        function add(item, width, role, active) {
            const b = mapped(item, width);
            if (!b || b.width < 5 || b.height < 5) return;
            const r = Math.min((item.radius ?? 0) * b.height / item.height, b.height / 2, b.width / 2);
            result.push({ box: b, radius: r, role: role, active: active });
        }
        // Layout items can describe a shared region for a whole grid,
        // without painting another background behind its individual keys.
        for (const item of surfaces) {
            if (!item || item.width < 5 || item.height < 5 || item.color?.a <= 0) continue;
            const width = Math.min(item.width, item.glassWidth ?? item.width);
            const front = Math.min(width, item.glassFront ?? 0);
            // Plain island chips already have a soft backdrop. Only opt in
            // selections and controls with an explicit reading role.
            const active = item.glassSelected || (item.color !== undefined && Qt.colorEqual(item.color, Theme.fill));
            if (front < width && (!island || active || item.glassRole !== Plate.Control))
                add(item, width, item.glassRole, active);
            if (front > 0) add(item, front, Plate.Control, true);
        }
        // Keep the selection even on a full keyboard. Then reserve space
        // for content with a specific reading need before ordinary tracks.
        result.sort((a,b) => Number(b.active) - Number(a.active)
            || Number(b.role !== Plate.Control) - Number(a.role !== Plate.Control)
            || a.box.width*a.box.height - b.box.width*b.box.height);
        return result;
    }

    Rectangle {
        x: 0; y: 5; width: 3; height: 3
        color: Qt.rgba(0.5, 1, table.count / 255, 1)
    }
    Repeater {
        model: table.count
        Item {
            required property int index
            x: 8 + 4 * index
            readonly property var entry: table.boxes[index]
            readonly property rect b: entry?.box ?? Qt.rect(0, 0, 0, 0)
            // Signed positions for controls partly scrolled out of view.
            // Two bytes per dimension keep fractions at desktop scales.
            component Pair: Rectangle {
                required property real value
                property real extra: 0
                width: 4; height: 2
                color: Qt.rgba(Math.floor(value / 32) / 255, value % 32 / 32, extra, 1)
            }
            Pair { y: 0; value: b.x + 1024; extra: Math.min(1, (entry?.radius ?? 0) / 128) }
            Pair { y: 2; value: b.y + 1024; extra: (entry?.role ?? 0) / 255 }
            Pair { y: 4; value: b.width }
            Pair { y: 6; value: b.height }
        }
    }
}
