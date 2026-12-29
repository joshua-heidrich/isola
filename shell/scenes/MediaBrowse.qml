// =============================================================================
// Playlists and the song search in the media scene. The playlists hang there as
// lenses with their covers in them; typing turns the place into the wheel of
// songs. A click or Enter plays, and the scene stays. Before all that, once, the
// way to connect Spotify. Same calls as media/Browse.qml of the other looks.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Widgets
import "../theme"
import "../liquid"
import "../services"

FocusScope {
    id: b

    property var player: null
    property bool active: false
    signal quit()
    readonly property bool ready: Spotify.link === "ok"
    readonly property bool asking: ask.text.trim() !== ""
    readonly property string trackId: String(player?.metadata?.["mpris:trackid"] ?? "").split("/").pop()
    readonly property var likes: Spotify.liked !== "" ? [{ uri: Spotify.liked, name: "Liked songs", liked: true }] : []
    readonly property var lists: likes.concat(Spotify.playlists)
    readonly property var hits: { const q = ask.text.trim().toLowerCase(); return q === "" ? [] : lists.filter(p => p.name.toLowerCase().includes(q)).slice(0, 2); }
    readonly property var rows: asking ? hits.concat(Spotify.songs) : []

    function takeFocus() { (ready ? ask : key).forceActiveFocus(); }
    function start(text) { ask.text = text; Spotify.search(text); field.at = -1; field.contentY = 0; Spotify.refresh(); takeFocus(); }
    function play(uri) { if (player && uri) player.openUri(uri); }
    onReadyChanged: if (active) takeFocus()
    // Enter plays the first song; a playlist above it is one key away
    Connections {
        target: Spotify
        function onAnsweredChanged() { Qt.callLater(() => { wheel.currentIndex = Math.max(0, Math.min(b.hits.length, wheel.count - 1)); }); }
    }

    Ask {
        id: ask
        visible: b.ready
        width: parent.width; height: 120
        size: 84
        hint: field.at >= 0 && b.lists[field.at] ? b.lists[field.at].name : "Search"
        ghost: b.rows[wheel.currentIndex]?.name ?? ""
        onEdited: t => Spotify.search(t)
        onKeyed: ev => {
            const down = ev.key === Qt.Key_Down ? 1 : ev.key === Qt.Key_Up ? -1 : 0, by = ev.key === Qt.Key_Right ? 1 : ev.key === Qt.Key_Left ? -1 : 0;
            if (ev.key === Qt.Key_Escape) { if (ask.text !== "") b.start(""); else b.quit(); }
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                // Not a result of what was typed before
                if (!b.asking) b.play(b.lists[field.at]?.uri);
                else if (!Spotify.searching || wheel.currentIndex < b.hits.length) b.play(b.rows[wheel.currentIndex]?.uri);
            }
            else if (b.asking && down > 0) wheel.incrementCurrentIndex();
            else if (b.asking && down < 0) wheel.decrementCurrentIndex();
            else if (!b.asking && (down || by && field.at >= 0)) field.go(field.at < 0 ? 0 : field.at + down * field.cols + by);
            else return;
            ev.accepted = true;
        }
    }

    // ---- The playlists ----
    Flickable {
        id: field
        readonly property int cols: Math.max(3, Math.round(width / 280))
        readonly property real cw: width / cols
        readonly property real ch: cw + 56
        property int at: -1
        function go(i) {
            at = Math.max(0, Math.min(b.lists.length - 1, i));
            const y = Math.floor(at / cols) * ch;
            if (y < contentY) roll.to = y; else if (y + ch > contentY + height - 120) roll.to = y + ch - height + 120; else return;
            roll.restart();
        }
        Spring { id: roll; target: field; property: "contentY"; kind: "glide" }
        anchors { fill: parent; topMargin: 170 }
        visible: opacity > 0.01
        opacity: b.ready && !b.asking ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        contentWidth: width
        contentHeight: Math.ceil(b.lists.length / cols) * ch
        bottomMargin: 120
        boundsBehavior: Flickable.DragOverBounds
        Repeater {
            model: b.lists
            Item {
                id: list
                required property var modelData
                required property int index
                readonly property bool here: index === field.at
                readonly property real place: y - field.contentY + height / 2
                x: (index % field.cols) * field.cw; y: Math.floor(index / field.cols) * field.ch
                width: field.cw; height: field.ch
                opacity: Math.max(0, Math.min(1, (place + 40) / 160, (field.height - place + 20) / 180))
                visible: opacity > 0.01
                Item {
                    id: disc
                    x: 0; y: 14
                    width: field.cw - 56; height: width
                    ClippingRectangle {
                        anchors { fill: parent; margins: 14 }
                        radius: width / 2
                        color: "transparent"
                        opacity: Theme.objectA
                        visible: art.status === Image.Ready
                        Image { id: art; anchors.fill: parent; source: list.modelData.art ?? ""; sourceSize: Qt.size(400, 400); fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true }
                    }
                    Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: list.here ? 12 : 8; color: Theme.text } }
                    Word { anchors.centerIn: parent; visible: art.status !== Image.Ready; text: list.modelData.liked ? "󰋑" : "󰲸"; size: 92 }
                }
                Word {
                    y: disc.y + disc.height + 14
                    width: disc.width
                    horizontalAlignment: Text.AlignHCenter
                    text: list.modelData.name
                    size: 26
                    dim: !list.here
                }
                Touch { of: disc; room: -8; near: 1.08; onEntered: field.at = list.index; onClicked: b.play(list.modelData.uri) }
            }
        }
    }

    // ---- The songs ----
    Wheel {
        id: wheel
        anchors { fill: parent; topMargin: 150 }
        size: 54
        visible: opacity > 0.01
        opacity: !b.ready || !b.asking ? 0 : Spotify.searching ? 0.6 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }
        model: ScriptModel { values: b.rows }
        round: true
        icon: m => m.art ?? ""
        title: m => m.name ?? ""
        tone: m => m.uri === "spotify:track:" + b.trackId ? Theme.accent : Theme.text
        sub: m => m.artist !== undefined ? m.artist : m.liked ? "everything you liked" : "your playlist"
        onPicked: e => b.play(e.uri)
        onAtYEndChanged: if (atYEnd && count > 0) Spotify.loadMore()
    }

    // ---- There is nothing, or it did not work ----
    Column {
        y: 190; width: parent.width
        spacing: 26
        visible: b.ready && says.text !== ""
        Word {
            id: says
            width: parent.width
            text: Spotify.error !== "" ? ({ offline: "Spotify is not reachable", limit: "Too many requests", denied: "Spotify refuses the access" })[Spotify.error] ?? "That did not work"
                : b.asking ? (!Spotify.searching && b.rows.length === 0 ? "No such song" : "") : Spotify.playlistsKnown && b.lists.length === 0 ? "No playlists yet" : ""
            size: 60; dim: true
        }
        Word { width: parent.width; visible: text !== ""; text: ({ limit: "It wants a pause; try again in a while.", denied: "The app needs the Web API, and its owner Premium." })[Spotify.error] ?? ""; size: 32; dim: true }
        Tell { visible: Spotify.error !== ""; text: "Try again"; onClicked: { const t = ask.text; Spotify.refresh(); Spotify.search(""); Spotify.search(t); } }
    }

    // Something to press that is only a word
    component Tell: Word {
        id: tell
        signal clicked()
        property bool able: true
        size: 44
        tone: Theme.accent
        dim: !able
        Touch { of: tell; enabled: tell.able; onClicked: tell.clicked() }
    }

    // ---- Once: connecting it ----
    Column {
        id: setup
        readonly property bool first: Spotify.link === "setup"
        readonly property bool valid: /^[0-9a-f]{32}$/i.test(key.text.trim())
        property bool copied: false
        function connect() { if (!first || valid) Spotify.login(first ? key.text.trim() : ""); }
        width: parent.width
        spacing: 66
        visible: Spotify.link === "setup" || Spotify.link === "login"
        Word { text: Spotify.connecting ? "Waiting for the browser" : "Connect Spotify"; size: 84 }
        Word {
            visible: !setup.first
            width: parent.width; wrapMode: Text.WordWrap
            text: Spotify.connecting ? "Allow the access there; the playlists show up here afterwards." : "Sign in once in the browser to see your playlists and to search."
            size: 36; dim: true
        }
        component Step: Item {
            id: step
            property int n: 1
            default property alias content: inside.data
            width: setup.width; height: inside.height
            Word { text: step.n; size: 84; dim: true }
            Column { id: inside; x: 110; width: parent.width - x; spacing: 14 }
        }
        Step {
            n: 1; visible: setup.first
            Word { width: parent.width; wrapMode: Text.WordWrap; text: "Create an app at Spotify, with “Web API” ticked. It needs Premium."; size: 36; dim: true }
            Tell { text: "Open the page"; onClicked: Quickshell.execDetached(["xdg-open", "https://developer.spotify.com/dashboard/create"]) }
        }
        Step {
            n: 2; visible: setup.first
            Word { width: parent.width; wrapMode: Text.WrapAnywhere; text: "Its redirect URI is " + Spotify.redirect; size: 36; dim: true }
            Tell { text: setup.copied ? "Copied" : "Copy it"; onClicked: { Quickshell.execDetached(["wl-copy", Spotify.redirect]); setup.copied = true; } }
        }
        Step {
            n: 3; visible: setup.first
            Ask { id: key; width: parent.width; height: 70; size: 44; hint: "Paste the client ID"; onKeyed: ev => { if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { setup.connect(); ev.accepted = true; } else if (ev.key === Qt.Key_Escape) { b.quit(); ev.accepted = true; } } }
            Tell { text: "Connect"; able: setup.valid; onClicked: setup.connect() }
        }
        Tell { visible: !setup.first; text: Spotify.connecting ? "Open the browser again" : "Sign in"; onClicked: setup.connect() }
    }
}
