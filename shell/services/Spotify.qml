pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// =============================================================================
// The user's playlists and the song search, for the media island. The lists
// come from scripts/spotify.py (Web API); playing goes to the running app over
// MPRIS, so no window comes to the front. Nothing runs before the island asks.
// =============================================================================
Singleton {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.config/isola/scripts/spotify.py"
    // What has to be registered with the app at Spotify (PORT in spotify.py)
    readonly property string redirect: "http://127.0.0.1:8898/callback"

    // "" not known yet | setup: no client ID | login: signed out | ok
    property string link: ""
    // Waiting for the browser
    readonly property bool connecting: loginProc.running
    // Of the last request: "" | offline | limit | denied | failed
    property string error: ""

    property var playlists: []
    property string liked: ""           // URI of the liked songs
    property bool playlistsKnown: false

    property string query: ""           // what is asked for
    property string answered: ""        // what `songs` belongs to
    property var songs: []
    property bool more: false
    readonly property bool searching: query !== "" && (query !== answered || searchProc.running)

    function parse(line) {
        try { return JSON.parse(line); } catch (e) { return { error: "failed" }; }
    }
    function fail(word) {
        if (word === "setup" || word === "login") {
            link = word;
            playlists = [];
            liked = "";
            playlistsKnown = false;
            songs = [];
            answered = "";
        } else error = word;
    }

    // ---- Sign-in ----
    function refresh() {
        error = "";
        if (!statusProc.running) statusProc.running = true;
    }
    Process {
        id: statusProc
        command: [root.helper, "status"]
        stdout: SplitParser {
            onRead: line => {
                root.link = root.parse(line).state ?? "setup";
                if (root.link === "ok" && !listProc.running) listProc.running = true;
            }
        }
    }
    // Again while it waits: the browser tab may be long gone
    function login(client) {
        error = "";
        loginProc.command = client ? [helper, "login", client] : [helper, "login"];
        if (loginProc.running) { loginProc.again = true; loginProc.running = false; }
        else loginProc.running = true;
    }
    Process {
        id: loginProc
        property bool again: false
        stdout: SplitParser {
            onRead: line => {
                const r = root.parse(line);
                if (r.error) root.fail(r.error);
                else root.refresh();
            }
        }
        onExited: if (again) { again = false; running = true; }
    }

    // ---- Playlists: first the last known ones, then the current ----
    Process {
        id: listProc
        command: [root.helper, "playlists"]
        stdout: SplitParser {
            onRead: line => {
                const r = root.parse(line);
                if (r.error) { root.fail(r.error); return; }
                root.playlistsKnown = true;
                root.liked = r.liked ?? "";
                // The same again would build the tiles anew
                if (JSON.stringify(r.playlists) !== JSON.stringify(root.playlists)) root.playlists = r.playlists;
            }
        }
    }

    // ---- Search: one request at a time, the latest text wins ----
    function search(text) {
        query = text.trim();
        error = "";
        if (query === "") {
            pause.stop();
            songs = [];
            answered = "";
            more = false;
        } else if (query !== answered) pause.restart();
    }
    Timer { id: pause; interval: 250; onTriggered: root.ask(0) }
    function ask(offset) {
        if (searchProc.running || query === "" || link !== "ok") return;
        searchProc.text = query;
        searchProc.command = [helper, "search", String(offset), query];
        searchProc.running = true;
    }
    function loadMore() { if (more && answered === query && songs.length < 200) ask(songs.length); }
    Process {
        id: searchProc
        property string text: ""
        stdout: SplitParser {
            onRead: line => {
                if (searchProc.text !== root.query) return;     // typed on
                const r = root.parse(line);
                if (r.error) { root.more = false; root.fail(r.error); }
                else {
                    root.error = "";
                    root.songs = r.offset === 0 ? r.songs : root.songs.concat(r.songs);
                    root.more = r.more && r.songs.length > 0;
                }
                root.answered = searchProc.text;
            }
        }
        onExited: if (root.query !== text && !pause.running) root.ask(0)
    }
}
