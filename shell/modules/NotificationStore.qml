// =============================================================================
// Notification backend (Quickshell NotificationServer owns
// org.freedesktop.Notifications). Pure data scope: the bell in the bar
// shows the count, the notification center island (NotificationCenter)
// renders the history. Popup toasts stay intentionally disabled.
// API: items / count / unseen / groupKeys / entriesOf(key) / dnd /
//      markSeen() / dismissGroup(key) / closeLatest() / closeAll() /
//      activate(n) / iconSource(n) / relTime(at, now) / arrived(n)
// Do not disturb keeps the bell quiet (no glow, no swing); it is persisted
// in ~/.local/state/quickshell/notifications-dnd.
// =============================================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../theme"

Scope {
    id: notifs

    property bool dnd: false
    property var items: []   // [{ n: Notification, at: Date }] - newest first
    readonly property int count: items.length
    // Everything that arrived after the notification center was last open
    property real seenAt: Date.now()
    readonly property int unseen: items.filter(e => e.at.getTime() > seenAt).length

    // A new notification came in (the bell swings unless dnd is on)
    signal arrived(var n)

    // One stack per app, newest app first; the key is stable while the
    // app keeps sending (desktop entry, else app name)
    function keyOf(n) { return n.desktopEntry || n.appName || "System"; }
    readonly property var groupKeys: {
        const keys = [];
        for (const e of items) {
            const k = keyOf(e.n);
            if (!keys.includes(k)) keys.push(k);
        }
        return keys;
    }
    function entriesOf(key) { return items.filter(e => keyOf(e.n) === key); }

    function markSeen() { seenAt = Date.now(); }

    function removeEntry(n) {
        items = items.filter(e => e.n !== n);
    }

    function dismissGroup(key) {
        for (const e of entriesOf(key)) e.n.dismiss();
    }

    function closeLatest() {
        if (items.length > 0) items[0].n.dismiss();
    }

    function closeAll() {
        for (const e of [...items]) e.n.dismiss();
    }

    // The default action, if the app offers one (usually "open this")
    function defaultAction(n) {
        for (const a of n.actions) if (a.identifier === "default") return a;
        return null;
    }
    // Runs the default action; the notification is done with afterwards
    function activate(n) {
        const a = defaultAction(n);
        if (!a) return false;
        a.invoke();
        if (!n.resident) n.dismiss();
        return true;
    }

    // Picture for a notification: its own image, else the app icon (a
    // path or a theme name), else the icon of its desktop entry; "" when
    // there is none (the card then shows the app's initial)
    function iconSource(n) {
        if (n.image) return n.image;
        const ic = n.appIcon;
        if (ic) {
            if (ic.startsWith("/")) return "file://" + ic;
            if (ic.startsWith("file://") || ic.startsWith("image://")) return ic;
            const p = Quickshell.iconPath(ic, true);
            if (p) return p;
        }
        const de = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null;
        if (de && de.icon) {
            const p = Quickshell.iconPath(de.icon, true);
            if (p) return p;
        }
        // Said only by name: the app of that name, if there is one
        const named = n.appName ? DesktopEntries.heuristicLookup(n.appName) : null;
        return named?.icon ? Quickshell.iconPath(named.icon, true) : "";
    }

    function relTime(at, now) {
        const s = Math.floor(((now ?? Date.now()) - at.getTime()) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min ago";
        if (s < 86400) return Math.floor(s / 3600) + " h ago";
        return Math.floor(s / 86400) + " d ago";
    }

    NotificationServer {
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            const entry = { n: n, at: new Date() };
            notifs.items = [entry, ...notifs.items];
            n.closed.connect(() => notifs.removeEntry(n));
            notifs.arrived(n);
        }
    }

    // ---- Do not disturb, persisted like the other shell toggles ----
    onDndChanged: if (dndFile.ready) dndFile.setText(dnd ? "on" : "off")
    FileView {
        id: dndFile
        property bool ready: false
        path: Theme.stateDir + "/notifications-dnd"
        onLoaded: {
            notifs.dnd = text().trim() === "on";
            ready = true;
        }
        // No file yet: dnd stays off, the first toggle writes it
        onLoadFailed: ready = true
    }
}
