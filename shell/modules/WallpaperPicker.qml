// =============================================================================
// Fullscreen wallpaper picker: a gallery of tiles on a darkened scrim, the
// whole collection visible at once (scrolls when it does not fit). Hovering
// or the arrow keys select a tile, Enter or a click applies it via
// wallpaper-set.sh (awww + matugen), Esc or a click outside a tile closes.
// The current wallpaper carries a badge. Tiles show the pre-generated
// thumbnails (~/.cache/wallpaper-thumbs, refreshed in parallel by
// wallpaper-thumbs.sh on open) instead of the full-size images.
//
// A picture and a video of the same name are one wallpaper in two versions,
// and so is a video alone (its first frame is the still one). Such a tile
// carries a switch, Still or Live: a click on a side applies that version,
// L flips it for Enter and for a click on the tile. With Live the selected
// tile plays a few seconds.
// =============================================================================
import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme"
import "../liquid"

Scope {
    id: picker

    property bool shown: false
    property int selectedIndex: 0
    readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/wallpapers"
    readonly property string thumbsDir: Quickshell.env("HOME") + "/.cache/wallpaper-thumbs"
    // The picture in use, and the video that plays above it, if one does
    property string currentStill: ""
    property string currentLive: ""
    property bool thumbsReady: false
    property bool previewsReady: false
    // The version that is applied next, where there are two: as it is now
    property bool wantsLive: false

    // [{ name, still, live }]: paths, "" where there is none
    property var walls: []
    readonly property var fileName: path => path.slice(path.lastIndexOf("/") + 1)
    function isCurrent(wall) {
        return wall.live !== "" && wall.live === currentLive
            || wall.still !== "" && wall.still === currentStill
            || wall.still === "" && currentStill.endsWith("/stills/" + fileName(wall.live) + ".png");
    }

    FolderListModel {
        id: files
        folder: "file://" + picker.wallDir
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"].concat(picker.videos.map(v => "*." + v))
        showDirs: false
        caseSensitive: false
        onStatusChanged: if (status === FolderListModel.Ready) picker.collect()
        onCountChanged: if (status === FolderListModel.Ready) picker.collect()
    }
    function collect() {
        const out = [], byName = {};
        for (let i = 0; i < files.count; i++) {
            const path = files.get(i, "filePath"), live = videos.includes(files.get(i, "fileSuffix").toLowerCase());
            const name = files.get(i, "fileName").replace(/\.[^.]*$/, "");
            const kind = live ? "live" : "still";
            // Two pictures of one name are two wallpapers
            if (byName[name] && byName[name][kind] === "") byName[name][kind] = path;
            else {
                const wall = { name: name, still: "", live: "" };
                wall[kind] = path;
                out.push(wall);
                byName[name] = byName[name] ?? wall;
            }
        }
        out.sort((a, b) => a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1);
        if (JSON.stringify(out) !== JSON.stringify(walls)) walls = out;
    }

    // As in is_video (scripts/lib.sh)
    readonly property var videos: ["webm", "mp4", "mkv", "mov", "gif"]

    // Thumbnails are 1300x812 (wallpaper-thumbs.sh)
    readonly property real tileAspect: Theme.liquid ? 1 : 1300 / 812      // glass: round lenses
    readonly property int tileRadius: 20

    function toggle() {
        if (shown) { shown = false; return; }
        currentWallFile.reload();
        currentLiveFile.reload();
        thumbsProc.running = true; // refresh thumbnails (a delta after the first run)
        shown = true;
    }

    Process {
        id: thumbsProc
        command: [Theme.scripts + "/wallpaper-thumbs.sh"]
        stdout: SplitParser { onRead: line => { if (line === "pictures") picker.thumbsReady = true; } }
        onExited: picker.thumbsReady = picker.previewsReady = true
    }

    function apply(wall) {
        if (!wall) return;
        Quickshell.execDetached([Theme.scripts + "/wallpaper-set.sh", wall.still || wall.live,
                                 wall.live !== "" && wantsLive ? "live" : "still"]);
        shown = false;
    }

    function prettyName(base) {
        let n = base.replace(/^\d+-?/, "").replace(/[-_]/g, " ").trim();
        if (n === "") n = base;
        return n.replace(/\S+/g, w => w.charAt(0).toUpperCase() + w.slice(1));
    }

    FileView {
        id: currentWallFile
        path: Theme.stateDir + "/wallpaper"
        onLoaded: picker.currentStill = text().trim()
        onLoadFailed: {}
    }
    FileView {
        id: currentLiveFile
        path: Theme.stateDir + "/wallpaper-live"
        printErrors: false
        // Read anew each time the picker opens, so the switch starts as it is now
        onLoaded: { picker.currentLive = text().trim(); picker.wantsLive = picker.currentLive !== ""; }
        onLoadFailed: { picker.currentLive = ""; picker.wantsLive = false; }
    }

    Linger { id: linger; on: picker.shown }
    LazyLoader {
        active: linger.live && !Theme.liquid     // glass: scenes/WallpaperScene.qml

        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: Theme.clearType ? "glass-sheet" : "wallpaper-picker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: picker.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            Arrival { id: way; z: 1; Component.onCompleted: open = Qt.binding(() => picker.shown) }

            readonly property int count: grid.count

            // focus:true is not reliable under a LazyLoader - request
            // focus explicitly once mapped
            Component.onCompleted: Qt.callLater(() => keyCatcher.forceActiveFocus())

            function applySelected() {
                if (count === 0) return;
                picker.apply(picker.walls[picker.selectedIndex]);
            }

            function select(idx) {
                if (count === 0) return;
                picker.selectedIndex = Math.max(0, Math.min(count - 1, idx));
                grid.positionViewAtIndex(picker.selectedIndex, GridView.Contain);
            }

            // Not in the first moment: a sheet that comes back while it still leaves takes the
            // keyboard anew, and that would count as a click elsewhere
            Timer { id: settled; property bool done: false; interval: 200; onTriggered: done = true; Component.onCompleted: start() }
            Connections {
                target: picker
                function onShownChanged() { settled.done = false; if (picker.shown) settled.restart(); }
            }
            HyprlandFocusGrab {
                windows: [ win ]
                active: picker.shown && settled.done
                onCleared: picker.shown = false
            }

            Focus {
                Component.onCompleted: amount = 1
                Behavior on amount { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
            }
            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true

                property real arrived: 0
                Component.onCompleted: arrived = 1
                Behavior on arrived { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }

                Keys.onPressed: ev => {
                    const cols = grid.columns;
                    if (ev.key === Qt.Key_Escape) picker.shown = false;
                    else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) win.applySelected();
                    else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Backtab) win.select(picker.selectedIndex - 1);
                    else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab) win.select(picker.selectedIndex + 1);
                    else if (ev.key === Qt.Key_Up) win.select(picker.selectedIndex - cols);
                    else if (ev.key === Qt.Key_Down) win.select(picker.selectedIndex + cols);
                    else if (ev.key === Qt.Key_L || ev.key === Qt.Key_Space) picker.wantsLive = !picker.wantsLive;
                    else if (ev.key === Qt.Key_Home) win.select(0);
                    else if (ev.key === Qt.Key_End) win.select(win.count - 1);
                    ev.accepted = true;
                }

                // Deep scrim; a click anywhere outside a tile dismisses
                Rectangle {
                    anchors.fill: parent
                    color: Theme.milk ? Theme.sheetBg : Theme.scrim
                    opacity: Theme.milk ? 1 : keyCatcher.arrived
                    MouseArea { anchors.fill: parent; onClicked: picker.shown = false }
                }

                // The page: soft entrance from 97% and transparent
                Item {
                    id: page
                    anchors { fill: parent; margins: 56; topMargin: Theme.milk ? above : 56; leftMargin: Theme.milk ? 0.06 * win.width : 56; rightMargin: anchors.leftMargin }
                    // Milk: a few pictures stand a little above the middle, more begin where all sheets do
                    readonly property real tall: header.height + 36 + Math.ceil(win.count / grid.columns) * grid.cellHeight
                    readonly property real above: tall < 0.7 * win.height ? 0.42 * (win.height - tall)
                        : 124 * Math.max(1, Math.min(1.3, win.width / 2360, win.height / 1328))
                    property real entrance: Theme.milk ? 1 : 0.97
                    transform: Translate { y: Theme.milk ? 16 * way.lift : 0 }
                    opacity: Theme.milk ? 1 : (entrance - 0.97) / 0.03     // (milk: it comes with its sheet)
                    scale: entrance
                    Component.onCompleted: entrance = 1
                    Behavior on entrance { Spring { kind: "sheet" } }

                    // ---- Header ----
                    Column {
                        id: header
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        spacing: 6

                        Eyebrow { visible: !Theme.milk; text: "WALLPAPER"; accent: true }
                        Text {
                            x: Theme.milk ? grid.gap / 2 : 0
                            text: Theme.milk ? "Wallpapers" : "Choose a wallpaper"
                            color: Theme.milk ? Theme.headline : Theme.scrimInk
                            font { family: Theme.headFont; pixelSize: Theme.milk ? 52 : Theme.fontDisplay; weight: Theme.milk ? Font.Bold : Font.DemiBold }
                        }
                        Text {
                            x: Theme.milk ? grid.gap / 2 : 0
                            text: win.count + (win.count === 1 ? " wallpaper" : " wallpapers")
                                + "   ·   Enter or click applies   ·   L switches still and live   ·   Esc closes"
                            color: Theme.milk ? Theme.textDim : Theme.scrimInkDim
                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                        }
                    }

                    // ---- Gallery ----
                    GridView {
                        id: grid
                        anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                        anchors.topMargin: 36
                        clip: true
                        cacheBuffer: 2000
                        boundsBehavior: Flickable.StopAtBounds
                        flickDeceleration: 4000

                        // As many columns as fit tiles of roughly 560px
                        readonly property int columns: Math.max(2, Math.floor(width / (Theme.liquid ? 420 : 560)))
                        readonly property int gap: Theme.liquid ? 84 : 24
                        cellWidth: Math.floor(width / columns)
                        readonly property int tileW: cellWidth - gap
                        readonly property int tileH: Math.round(tileW / picker.tileAspect)
                        cellHeight: tileH + gap + 44

                        model: picker.walls

                        // Tiles pop in one after another
                        populate: Transition {
                            id: popIn
                            SequentialAnimation {
                                PauseAnimation { duration: Math.min(360, popIn.ViewTransition.index * 18) }
                                ParallelAnimation {
                                    NumberAnimation { property: "opacity"; from: Theme.milk ? 1 : 0; to: 1; duration: Theme.animSheet; easing.type: Easing.OutCubic }
                                    Spring { property: "scale"; from: 0.94; to: 1; kind: "sheet" }
                                }
                            }
                        }

                        delegate: Item {
                            id: cell
                            required property int index
                            required property var modelData
                            width: grid.cellWidth
                            height: grid.cellHeight

                            readonly property bool selected: index === picker.selectedIndex
                            readonly property bool current: picker.isCurrent(modelData)
                            readonly property bool live: modelData.live !== ""

                            // Start with the wallpaper in use selected and in view
                            Component.onCompleted: {
                                if (!current) return;
                                picker.selectedIndex = index;
                                Qt.callLater(() => grid.positionViewAtIndex(index, GridView.Contain));
                            }

                            // The gap around the tile behaves like the scrim
                            MouseArea { anchors.fill: parent; onClicked: picker.shown = false }

                            Item {
                                id: tile
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: grid.gap / 2
                                width: grid.tileW
                                height: grid.tileH
                                scale: cell.selected ? (Theme.liquid ? 1.09 : 1.03) : 1
                                Behavior on scale { Spring { kind: "press" } }

                                Lens { radius: width / 2; rim: 9; border.color: cell.current ? Theme.accent : Theme.text }

                                // Rounded mask for image + dim overlay
                                Rectangle {
                                    id: maskShape
                                    anchors.fill: parent
                                    anchors.margins: Theme.liquid ? 13 : 0
                                    radius: Theme.liquid ? width / 2 : picker.tileRadius
                                    visible: false
                                    layer.enabled: true
                                    layer.smooth: true
                                }

                                Item {
                                    anchors.fill: parent
                                    anchors.margins: Theme.liquid ? 13 : 0
                                    layer.enabled: true
                                    layer.smooth: true
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: maskShape
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 0.5
                                    }

                                    // Placeholder until the thumbnails are ready
                                    Rectangle { anchors.fill: parent; color: Theme.surfaceAlt }

                                    Image {
                                        anchors.fill: parent
                                        source: picker.thumbsReady
                                            ? "file://" + picker.thumbsDir + "/" + picker.fileName(cell.modelData.still || cell.modelData.live) + ".jpg"
                                            : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        opacity: status === Image.Ready ? 1 : 0
                                        Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    }

                                    // A live one shows what it does
                                    Loader {
                                        anchors.fill: parent
                                        active: cell.live && cell.selected && picker.wantsLive && picker.previewsReady
                                        sourceComponent: AnimatedImage {
                                            source: "file://" + picker.thumbsDir + "/" + picker.fileName(cell.modelData.live) + ".gif"
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: false
                                            opacity: status === Image.Ready ? 1 : 0
                                            Behavior on opacity { enabled: !Theme.milk; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                        }
                                    }

                                    // Rest the eye on the selection: everything else sits a step back
                                    Rectangle {
                                        anchors.fill: parent
                                        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.38)
                                        opacity: cell.selected || Theme.clearType ? 0 : 1
                                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    }

                                    // Badge on the wallpaper in use
                                    Plate {
                                        anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                                        width: badge.implicitWidth + 24
                                        height: 30
                                        radius: Theme.pill
                                        color: Theme.solidAccent
                                        visible: !Theme.liquid
                                        opacity: cell.current ? 1 : 0
                                        scale: cell.current ? 1 : 0.8
                                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                        Behavior on scale { Spring { kind: "press" } }
                                        Text {
                                            id: badge
                                            anchors.centerIn: parent
                                            text: "CURRENT"
                                            color: Theme.solidAccentFg
                                            font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow - 2; bold: true; letterSpacing: 2 }
                                        }
                                    }
                                }

                                // Accent frame on the selection
                                Rectangle {
                                    visible: !Theme.liquid
                                    anchors.fill: parent
                                    radius: picker.tileRadius
                                    color: "transparent"
                                    border.width: 3
                                    border.color: Theme.solidAccent
                                    opacity: cell.selected ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: picker.selectedIndex = cell.index
                                    onClicked: { picker.selectedIndex = cell.index; win.applySelected(); }
                                }

                                // Two versions: the switch lies on the picture, dark like a
                                // caption, so it reads on every wallpaper
                                Rectangle {
                                    visible: cell.live
                                    // (glass: two words below the name)
                                    anchors.right: parent.right
                                    anchors.top: Theme.liquid ? parent.bottom : parent.top
                                    anchors.rightMargin: Theme.liquid ? (parent.width - width) / 2 : 14
                                    anchors.topMargin: Theme.liquid ? 42 : 14
                                    width: 176
                                    height: 38
                                    radius: Theme.pill
                                    color: Theme.liquid ? "transparent" : Qt.rgba(0, 0, 0, 0.58)
                                    opacity: cell.selected ? 1 : 0.75
                                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                                    Rectangle {
                                        id: thumb
                                        property bool settled: false
                                        Component.onCompleted: Qt.callLater(() => settled = true)
                                        visible: !Theme.liquid
                                        y: 4
                                        x: 4 + (picker.wantsLive ? width : 0)
                                        width: (parent.width - 8) / 2
                                        height: parent.height - 8
                                        radius: Theme.pill
                                        color: cell.selected ? Theme.solidAccent : Qt.rgba(1, 1, 1, 0.18)
                                        Behavior on x { enabled: thumb.settled; Spring { kind: "snappy" } }
                                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    }
                                    Underline { host: thumb; opacity: cell.selected ? 1 : 0 }
                                    Row {
                                        anchors { fill: parent; margins: 4 }
                                        Repeater {
                                            model: ["Still", "Live"]
                                            Item {
                                                id: side
                                                required property string modelData
                                                required property int index
                                                readonly property bool on: picker.wantsLive === (index === 1)
                                                width: thumb.width
                                                height: parent.height
                                                scale: sideArea.pressed ? 0.94 : 1
                                                Behavior on scale { Spring { kind: "press" } }
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: side.modelData
                                                    color: Theme.liquid ? (side.on ? Theme.text : Theme.textDim) : side.on && cell.selected ? Theme.solidAccentFg : side.on || sideArea.containsMouse ? "#ffffff" : Qt.rgba(1, 1, 1, 0.65)
                                                    Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                                                    font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true }
                                                }
                                                MouseArea {
                                                    id: sideArea
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onEntered: picker.selectedIndex = cell.index
                                                    onClicked: {
                                                        picker.selectedIndex = cell.index;
                                                        picker.wantsLive = side.index === 1;
                                                        win.applySelected();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Name below the tile; the selection reads in full ink
                            Text {
                                anchors { top: tile.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
                                width: grid.tileW
                                text: picker.prettyName(cell.modelData.name)
                                color: Theme.milk ? (cell.selected ? Theme.text : Theme.textDim) : cell.selected ? Theme.scrimInk : Theme.scrimInkDim
                                Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: cell.selected ? Font.DemiBold : Font.Normal }
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
