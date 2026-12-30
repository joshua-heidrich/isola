// =============================================================================
// The lower half of the media island: a search field over the user's
// playlists, with the liked songs as a card of their own above them. Text in it searches all songs on Spotify (playlists whose name
// matches come first). A click or Enter plays, and the island stays.
// =============================================================================
import QtQuick
import QtQuick.Effects
import Quickshell
import "../../theme"
import "../../liquid"
import "../../services"
import ".."

Item {
    id: browse

    property var player: null
    property bool active: false
    readonly property bool ready: Spotify.link === "ok"
    readonly property bool asking: search.text.trim() !== ""
    readonly property string trackId: String(player?.metadata?.["mpris:trackid"] ?? "").split("/").pop()

    function takeFocus() { if (ready) search.takeFocus(); else setup.takeFocus(); }
    function start(text) {
        search.setText(text);
        grid.currentIndex = -1;
        onLiked = false;
        grid.positionViewAtBeginning();
        Spotify.refresh();
        takeFocus();
    }
    function play(uri) { if (player && uri) player.openUri(uri); }
    onReadyChanged: if (active) takeFocus()

    // The arrow keys are on the card above the tiles
    property bool onLiked: false
    readonly property var likedEntry: ({ uri: Spotify.liked, name: "Liked Songs", liked: true })
    readonly property var hits: {
        const q = search.text.trim().toLowerCase();
        if (q === "") return [];
        const liked = Spotify.liked !== "" && q.length > 1 && "liked songs".startsWith(q) ? [likedEntry] : [];
        return liked.concat(Spotify.playlists.filter(p => p.name.toLowerCase().includes(q))).slice(0, 2);
    }
    // Old results stay until the new ones are in
    readonly property var rows: asking ? hits.concat(Spotify.songs) : []
    // Enter plays the first song; a playlist above it is one key away
    Connections {
        target: Spotify
        function onAnsweredChanged() {
            Qt.callLater(() => {
                list.currentIndex = Math.min(browse.hits.length, list.count - 1);
                list.positionViewAtBeginning();
            });
        }
    }

    SearchPill {
        id: search
        anchors { left: parent.left; right: parent.right; top: parent.top }
        implicitHeight: 48
        visible: browse.ready
        placeholder: "Search all songs on Spotify…"
        onTextChanged: Spotify.search(text)
        onKeyPressed: ev => {
            const view = browse.asking ? list : grid;
            const step = browse.asking ? 1 : grid.columns;
            const at = view.currentIndex;
            let to = at;
            // Between the card and the first row of tiles
            if (!browse.asking && Spotify.liked !== "") {
                if (ev.key === Qt.Key_Down && at < 0 && !browse.onLiked
                    || ev.key === Qt.Key_Up && at >= 0 && at < step) {
                    browse.onLiked = true;
                    grid.currentIndex = -1;
                    grid.positionViewAtBeginning();
                    ev.accepted = true;
                    return;
                }
                if (browse.onLiked && (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter)) {
                    browse.play(Spotify.liked);
                    ev.accepted = true;
                    return;
                }
                if (ev.key === Qt.Key_Down) browse.onLiked = false;
            }
            if (ev.key === Qt.Key_Down) to = at < 0 ? 0 : at + step;
            else if (ev.key === Qt.Key_Up) to = at - step;
            else if (!browse.asking && at >= 0 && ev.key === Qt.Key_Right) to = at + 1;
            else if (!browse.asking && at >= 0 && ev.key === Qt.Key_Left) to = at - 1;
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                // Not a result of what was typed before
                if (!browse.asking) browse.play(Spotify.playlists[at]?.uri);
                else if (!Spotify.searching || at < browse.hits.length) browse.play(browse.rows[at]?.uri);
            } else return;
            if (to !== at && to >= 0) view.currentIndex = Math.min(view.count - 1, to);
            ev.accepted = true;
        }
    }

    Item {
        id: area
        anchors { left: parent.left; right: parent.right; top: search.bottom; topMargin: 12; bottom: parent.bottom }
        visible: browse.ready

        // What scrolls dissolves at the lower edge (the cover shines through
        // the island, so there is no color to fade into)
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: edge
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        GridView {
            id: grid
            readonly property int columns: 5
            anchors.fill: parent
            cellWidth: Math.floor(width / columns)
            cellHeight: cellWidth + (Theme.liquid ? 62 : 46)
            bottomMargin: 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Spotify.playlists
            // Nothing is chosen before the arrow keys are used
            onModelChanged: currentIndex = -1
            header: Item {
                width: grid.width
                height: Spotify.liked !== "" ? card.height + 14 : 0
                visible: Spotify.liked !== ""
                Item {
                    anchors { fill: card; margins: -6 }
                    HoverField { active: browse.onLiked; selection: true; radius: Theme.corner(26) }
                }
                LikedCard {
                    id: card
                    // In line with the covers below
                    x: 10
                    y: 6
                    width: grid.cellWidth * grid.columns - 20
                    current: browse.onLiked
                    onPicked: browse.play(Spotify.liked)
                }
            }
            currentIndex: -1
            highlightFollowsCurrentItem: true
            highlightMoveDuration: Theme.animSheet
            property real there: browse.asking ? 0 : 1
            opacity: Theme.milk ? 1 : there
            layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
            layer.effect: CodeFade { strength: grid.there; least: 0.5 }
            visible: there > 0
            Behavior on there { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            delegate: PlaylistTile {
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                playlist: modelData
                current: GridView.isCurrentItem
                onPicked: browse.play(modelData.uri)
            }
        }

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            bottomMargin: 24
            boundsBehavior: Flickable.StopAtBounds
            // Keeps the rows that stay, and with them the place in the list
            model: ScriptModel { values: browse.rows }
            highlightMoveDuration: Theme.animBase
            property real there: !browse.asking ? 0 : Spotify.searching ? 0.55 : 1
            opacity: Theme.milk ? 1 : there
            layer.enabled: Theme.milk && there > 0 && there < 1     // (pictures: codefade.frag)
            layer.effect: CodeFade { strength: list.there; least: 0.5 }
            visible: there > 0
            Behavior on there { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            onAtYEndChanged: if (atYEnd && count > 0) Spotify.loadMore()
            delegate: SongRow {
                required property var modelData
                required property int index
                width: list.width
                height: 58
                entry: modelData
                current: ListView.isCurrentItem
                playing: modelData.uri === "spotify:track:" + browse.trackId
                onHovered: list.currentIndex = index
                onPicked: browse.play(modelData.uri)
            }
        }
    }
    Item {
        id: edge
        anchors.fill: area
        visible: false
        layer.enabled: true
        Rectangle {
            id: ramp
            anchors.fill: parent
            readonly property Flickable view: browse.asking ? list : grid
            readonly property real rest: view.contentHeight + view.bottomMargin - view.height - (view.contentY - view.originY)
            gradient: Gradient {
                GradientStop { position: 0.84; color: "#ffffffff" }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 1 - Math.min(1, Math.max(0, ramp.rest / 40))) }
            }
        }
    }

    // ---- Nothing in yet ----
    Skeleton {
        anchors { left: area.left; top: area.top; leftMargin: 10; topMargin: 6 }
        visible: waiting.visible
        width: grid.cellWidth * grid.columns - 20
        height: 88
        radius: Theme.corner(20)
    }
    Row {
        id: waiting
        anchors { fill: area; topMargin: 102 }
        visible: browse.ready && !browse.asking && !Spotify.playlistsKnown && Spotify.error === ""
        Repeater {
            model: 5
            Item {
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                Skeleton { x: 10; y: 10; width: parent.width - 20; height: width; radius: Theme.corner(14); step: parent.index }
            }
        }
    }
    Column {
        anchors { left: area.left; right: area.right; top: area.top; leftMargin: 8; topMargin: 8 }
        visible: browse.ready && Spotify.searching && browse.rows.length === 0 && Spotify.error === ""
        spacing: 20
        Repeater {
            model: 5
            Skeleton { required property int index; width: 420 - 50 * (index % 3); height: 38; step: index }
        }
    }

    // ---- There is nothing, or it did not work ----
    Text {
        anchors.centerIn: area
        readonly property bool none: browse.asking
            ? !Spotify.searching && browse.rows.length === 0
            : Spotify.playlistsKnown && Spotify.playlists.length === 0
        visible: browse.ready && Spotify.error === "" && none
        text: browse.asking ? "No song found" : "No playlists yet"
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.fontBody }
    }
    LoadError {
        anchors { left: area.left; right: area.right; top: area.top }
        visible: browse.ready && Spotify.error !== ""
        title: ({ offline: "Spotify is not reachable", limit: "Too many requests",
                  denied: "Spotify refuses the access" })[Spotify.error] ?? "That did not work"
        detail: ({ limit: "Spotify wants a pause; try again in a while.",
                   denied: "The app needs the Web API, and its owner Premium." })[Spotify.error] ?? ""
        onRetry: { Spotify.refresh(); Spotify.search(""); Spotify.search(search.text); }
    }

    SpotifySetup {
        id: setup
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 8; rightMargin: 8 }
        visible: Spotify.link === "setup" || Spotify.link === "login"
    }
}
