// =============================================================================
// Dynamic Island base for overlays. The panel lives INSIDE the bar's own
// window (parented into bar.overlayLayer), so the pill genuinely morphs into
// the panel - no separate surface is stacked on top of the bar.
//
// Usage:  IslandPanel { host: bar.overlayLayer; panelWidth/panelHeight; ... }
// Open:   toggle(bar.pillRect("name")) - pill rect in window coordinates
// Keys:   Escape closes every island here (unaccepted key events bubble up
//         from the island's focus item); islands only handle their extras.
// =============================================================================
import QtQuick
import Quickshell
import "../theme"
import "../liquid"
import "../services"

Scope {
    id: island

    property int panelWidth: 400
    property int panelHeight: 500
    // Grow leftwards from the trigger pill (keep its right edge) instead of
    // centering - for pills with neighbors to their right
    property bool expandLeft: false
    // false: the island keeps its own width even when the pill it grows out
    // of is wider right now (the center pill while music plays)
    property bool fitPill: true
    // Layout whose children rise in one after the other on opening
    property alias cascade: cas.target
    property Item focusTarget: null
    // What the island is about, for a look that draws it: launcher calendar
    // weather media notifications capture passwords net bt settings power
    property string sign: ""
    // What a look shows instead of the box, by name (Looks.scene): a scene as large as the desk.
    // It shows the same data; everything below about boxes does not concern it
    property string scene: sign
    // It has a window of its own and only keeps `shown` and the like here
    property bool sheet: false
    readonly property bool staged: Looks.scene(scene) !== ""
    // Fullscreen layer inside the bar window that hosts all islands
    property Item host: null
    default property alias contentData: slot.data

    property bool shown: false      // surface visible (scrim active)
    property bool expanded: false   // drives the morph animation
    property bool fading: false     // final crossfade of the box over the pill
    // The box stands for the pill it came out of
    // (or there was another one, whose pill is still under the body)
    readonly property bool covers: sheet ? false : Theme.milk ? shown && !fading : expanded
    // Opening or closing: the content fades in slower than it leaves. The
    // morph itself runs on "smooth" both ways, without any overshoot.
    property bool opening: false

    // Trigger pill rectangle the box morphs out of and back onto
    property rect originRect: Qt.rect(1910, 9, 40, 40)

    // Where that pill rests. Differs from originRect when the island opens
    // while its pill is still pushed aside by another one: the box leaves
    // from where the pill is, but opens at and returns to its home.
    property rect homeRect: Qt.rect(0, 0, 0, 0)

    // Milk: from one open island to the next the body flows over. The new one sets out from where
    // the other one is, and that lies on top of it, without a ground of its own, until its words are gone
    readonly property bool flows: Theme.milk && !sheet
    property var before: null           // the one it took over from
    property var after: null            // the one that took over from it
    property rect startRect: Qt.rect(0, 0, 0, 0)
    readonly property rect from: startRect.width > 0 ? startRect : originRect
    readonly property alias body: box
    function handOver(next) {
        fadeTimer.stop(); unloadTimer.stop();
        animEnabled = false;
        after = next;
        wanted = false; opening = false; expanded = false;
        left.restart();
    }
    Timer { id: left; interval: 110; onTriggered: { island.shown = false; island.after = null; } }

    // What the open box is aligned to, when that is not the pill itself: a
    // tile is one of a group, the island takes the place of the group
    property rect anchorRect: Qt.rect(0, 0, 0, 0)
    readonly property rect stand: anchorRect.width > 0 ? anchorRect : originRect

    // Everything the box covers between opening and closing. It only grows
    // while the island is shown (the box springs after a content change), and
    // tells the bar where the window has pixels (Bar.qml, drawn region).
    property rect reach: Qt.rect(0, 0, 0, 0)
    function extendReach() {
        if (!shown || sheet) { reach = Qt.rect(0, 0, 0, 0); return; }
        const t = Qt.rect(box.targetX, box.targetY, box.targetW, panelHeight);
        const all = [originRect, from, t].concat(reach.width > 0 ? [reach] : []);
        // (turned around half way, the box may pass outside of both its ends: some room ahead of it)
        if (animEnabled && !within(box.now, reach)) all.push(Qt.rect(box.now.x - 32, box.now.y, box.now.width + 64, box.now.height + 32));
        const x = Math.min(...all.map(r => r.x)), y = Math.min(...all.map(r => r.y));
        reach = Qt.rect(x, y, Math.max(...all.map(r => r.x + r.width)) - x, Math.max(...all.map(r => r.y + r.height)) - y);
    }
    function within(r, all) {
        return r.x >= all.x && r.y >= all.y && r.x + r.width <= all.x + all.width && r.y + r.height <= all.y + all.height;
    }
    onShownChanged: if (shown) extendReach(); else reachTimer.restart()
    // The last frame of the box may still be on its way when it is gone: the bounds outlive it
    Timer { id: reachTimer; interval: 100; onTriggered: if (!island.shown) island.extendReach() }
    onOriginRectChanged: extendReach()
    onPanelHeightChanged: extendReach()

    signal aboutToOpen()            // e.g. refresh data

    // Geometry animations only run while this is true. openFrom() snaps the
    // collapsed box onto the pill first (no animation) - otherwise the first
    // open would visibly fly in from wherever the box last sat.
    property bool animEnabled: false
    property bool wanted: false         // from the click on, before it is there
    onWantedChanged: { Scenes.open += wanted ? 1 : -1; if (!wanted) Scenes.closed = Date.now(); }

    function openFrom(r) {
        animEnabled = false;
        const other = flows ? Scenes.body : null;
        left.stop(); after = null;
        startRect = other && other !== island && other.shown && !other.fading ? other.body.now : Qt.rect(0, 0, 0, 0);
        before = startRect.width > 0 ? other : null;
        if (before) before.handOver(island);
        if (flows) Scenes.body = island;
        if (r !== undefined && r.width > 0) originRect = r;
        unloadTimer.stop();
        fadeTimer.stop();
        fading = false;
        aboutToOpen();
        shown = true;
        wanted = true;
        cas.arm();
        Qt.callLater(() => {
            animEnabled = true;
            cas.start();
            opening = true;
            if (homeRect.width > 0) originRect = homeRect;
            expanded = true;
            startRect = Qt.rect(0, 0, 0, 0);
            if (focusTarget && !staged && !sheet) focusTarget.forceActiveFocus();
        });
    }

    function close() {
        if (!shown || after) return;
        wanted = false;
        opening = false;
        expanded = false;
        fadeTimer.restart();
    }

    function toggle(r) {
        if (shown && expanded) close();
        else openFrom(r);
    }

    Cascade { id: cas }

    // Collapse sequence: the geometry springs back onto the pill rect;
    // meanwhile the real pill is already restored underneath the opaque box
    // (the shell keys hiddenPill off `expanded`, not `shown`). Once the box
    // has landed it crossfades away over the identical pill - no hard swap.
    Timer {
        id: fadeTimer
        // The smooth spring is within 3 % of the pill after ~125ms (it
        // settles fully at 230ms), so the crossfade can start there
        interval: island.staged ? 250 : 125
        onTriggered: {
            island.fading = true;
            unloadTimer.restart();
        }
    }
    Timer {
        id: unloadTimer
        interval: 90
        onTriggered: {
            island.shown = false;
            island.fading = false;
        }
    }

    Item {
        id: surface
        parent: island.host
        z: island.after ? 1 : 0
        width: parent ? parent.width : 0
        height: parent ? parent.height : 0
        visible: island.shown && !island.sheet
        readonly property rect reach: island.staged && island.shown ? Qt.rect(0, 0, width, height) : island.reach
        // Where the open box stands: whatever pill is there leaves (Bar.qml)
        readonly property rect over: island.expanded && !island.sheet && !island.staged
            ? Qt.rect(box.targetX, box.targetY, box.targetW, island.panelHeight) : Qt.rect(0, 0, 0, 0)
        readonly property bool focused: island.expanded
        readonly property real pictures: slot.pictures      // (Bar.qml hands it to the material)

        // Invisible scrim: clicking outside the panel closes it. It starts
        // below the bar strip so the other trigger pills stay clickable and
        // switch islands directly (the box swallows its own clicks).
        SceneLoader {
            anchors.fill: parent
            active: island.staged && island.shown
            name: island.scene; panel: island
        }
        MouseArea {
            visible: !island.staged
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; top: parent.top }
            anchors.topMargin: Theme.barHeight
            onClicked: island.close()
        }

        Rectangle {
            id: box
            visible: !island.staged
            // Content-driven width, by default never narrower than the
            // trigger pill: the pill itself grows into the panel
            readonly property real targetW: island.fitPill
                ? Math.max(island.panelWidth, island.originRect.width) : island.panelWidth
            readonly property real targetX: island.expandLeft
                ? Math.max(10, island.stand.x + island.stand.width - targetW)
                : Math.max(10, Math.min(
                    island.stand.x + island.stand.width / 2 - targetW / 2,
                    surface.width - targetW - 10))
            // Keep the pill's own top margin to the screen edge
            readonly property real targetY: island.originRect.y
            onTargetXChanged: island.extendReach()
            onTargetWChanged: island.extendReach()
            readonly property rect now: Qt.rect(x, y, width, height)
            onNowChanged: if (island.shown && !island.within(now, island.reach)) island.extendReach()

            readonly property var led: island.after?.body ?? null
            x: led ? led.x : island.expanded ? targetX : island.from.x
            y: led ? led.y : island.expanded ? targetY : island.from.y
            width: led ? led.width : island.expanded ? targetW : island.from.width
            height: led ? led.height : island.expanded ? island.panelHeight : island.from.height
            radius: island.expanded || led || island.startRect.width > 0 ? Theme.islandRadius : Math.min(Looks.current?.collapsed ?? 999, height / 2)
            // Glass: nothing at all, the content floats. The desk steps back
            // instead (Focus in Bar.qml)
            color: Looks.current?.panel || led ? "transparent" : Theme.bg
            opacity: island.fading ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }
            // Same frame as active windows (Hyprland active border); fades in
            // with the expansion, the collapsed pill shape stays frameless.
            // Only the solid surface has frames; glass, blur and flat don't.
            border.width: island.expanded && Theme.framed ? 4 : 0
            border.color: Theme.accent
            clip: true
            Behavior on border.width { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

            // One spring for all of the geometry, so the box moves as one shape
            Behavior on x { enabled: island.animEnabled; Spring { kind: "smooth" } }
            Behavior on y { enabled: island.animEnabled; Spring { kind: "smooth" } }
            Behavior on width { enabled: island.animEnabled; Spring { kind: "smooth" } }
            Behavior on height { enabled: island.animEnabled; Spring { kind: "smooth" } }
            Behavior on radius { enabled: island.animEnabled; Spring { kind: "smooth" } }

            // The look's own ground for it
            Backing { sign: island.sign; open: island.expanded; full: Qt.size(box.targetW, island.panelHeight); radius: box.radius }

            // Don't let clicks inside the panel fall through to the scrim
            MouseArea { anchors.fill: parent; onClicked: {} }

            Item {
                id: slot
                // Fixed target size: content never reflows during the morph,
                // it is revealed by the growing (clipping) panel instead
                width: box.targetW
                height: island.panelHeight
                // It also stands still on the screen while the box around it
                // moves: the box uncovers it, nothing travels sideways
                x: box.targetX - box.x
                // The content materializes: it fades in while settling from
                // slightly small at the top edge, and leaves quickly so the
                // collapsing box doesn't drag it along
                opacity: Theme.milk || island.expanded ? 1 : 0
                // Milk: type fades here, pictures in the material (liquid/Arrival.qml)
                property real there: island.expanded ? 1 : 0
                property real pictures: island.expanded ? 1 : 0
                visible: !Theme.milk || there > 0
                layer.enabled: Theme.milk && there < 1
                layer.effect: CodeFade { strength: slot.there; least: 0.3 }      // (below that it would hide the words of the pill)
                Behavior on there {
                    SequentialAnimation {
                        PauseAnimation { duration: !island.opening ? 0 : island.before ? 60 : 12 }
                        NumberAnimation { duration: island.opening ? 120 : 55; easing.type: island.opening ? Easing.InOutQuad : Easing.OutQuad }
                    }
                }
                Behavior on pictures { NumberAnimation { duration: island.opening ? 160 : 50; easing.type: island.opening ? Easing.InOutQuad : Easing.OutQuad } }
                scale: island.expanded ? 1 : 0.94
                transformOrigin: Item.Top
                Behavior on opacity {
                    NumberAnimation { duration: island.opening ? 120 : 60; easing.type: Easing.OutCubic }
                }
                Behavior on scale { enabled: island.animEnabled; Spring { kind: "smooth" } }

                // Escape closes any island; other keys stay with the content
                Keys.onPressed: ev => {
                    if (ev.key === Qt.Key_Escape) {
                        island.close();
                        ev.accepted = true;
                    }
                }
            }
        }
    }
}
