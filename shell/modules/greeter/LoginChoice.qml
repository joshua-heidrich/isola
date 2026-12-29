// =============================================================================
// Who logs in, and into which session. Users come from the system's account
// list, sessions from the file greeter.nix builds out of the installed
// session entries ($QS_GREETER_SESSIONS). The last login of both is kept in
// $QS_GREETER_MEMORY.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: choice

    property var users: []              // [{ key, label }]
    // The samples only show in the preview
    property var sessions: [
        { key: "hyprland-uwsm", label: "Hyprland", exec: "", desktop: "Hyprland" },
        { key: "gnome", label: "GNOME", exec: "", desktop: "GNOME" }
    ]
    property string user: ""
    property string session: "hyprland-uwsm"

    readonly property var picked: sessions.find(s => s.key === session) ?? sessions[0]
    readonly property string command: picked.exec
    readonly property var environment: [
        "XDG_SESSION_TYPE=wayland",
        "XDG_SESSION_DESKTOP=" + picked.key,
        "DESKTOP_SESSION=" + picked.key,
        "XDG_CURRENT_DESKTOP=" + picked.desktop
    ]

    // What was remembered and still exists wins over the defaults
    property var last: ({})
    function settle() {
        user = (users.find(u => u.key === last.user) ?? users[0])?.key ?? "";
        const kept = sessions.find(s => s.key === last.session);
        if (kept) session = kept.key;
    }
    function remember() {
        memory.setText(JSON.stringify({ user: user, session: session }) + "\n");
    }

    Process {
        running: true
        command: ["getent", "passwd"]
        stdout: StdioCollector {
            onStreamFinished: {
                choice.users = text.split("\n").map(l => l.split(":"))
                    .filter(f => f.length >= 7 && +f[2] >= 1000 && +f[2] < 30000 && !/(nologin|false)$/.test(f[6]))
                    .map(f => ({ key: f[0], label: f[4].split(",")[0] || f[0] }));
                choice.settle();
            }
        }
    }
    FileView {
        path: Quickshell.env("QS_GREETER_SESSIONS") ?? ""
        blockLoading: true
        printErrors: false
        onLoaded: {
            const list = JSON.parse(text());
            choice.sessions = list.sessions;
            choice.session = list.preferred;
            choice.settle();
        }
    }
    FileView {
        id: memory
        path: Quickshell.env("QS_GREETER_MEMORY") ?? ""
        blockWrites: true
        printErrors: false
        onLoaded: {
            try { choice.last = JSON.parse(text()); } catch (e) { return; }
            choice.settle();
        }
    }
}
