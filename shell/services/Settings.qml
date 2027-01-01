pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// =============================================================================
// What the system configuration says about the shell: the NixOS module writes
// /etc/sukashi/settings.json from the sukashi.* options (modules/desktop.nix).
// Every part here has a default, so the shell also runs without the file.
// SUKASHI_SETTINGS names another file, for development.
// =============================================================================
Singleton {
    id: root

    readonly property var values: {
        try { return JSON.parse(file.text() || legacy.text()) ?? {}; } catch (e) { return {}; }
    }
    // { city, latitude, longitude }; null hides the weather
    readonly property var weather: values.weather ?? null
    // AI workspace, launcher chats and the provider switch
    readonly property bool ai: values.ai ?? false
    // Passwords island (needs Chrome)
    readonly property bool passwords: values.passwords ?? false
    // Part of the name of the player the media pill follows; "" = any but browsers
    readonly property string player: values.player ?? ""
    // Apps with a workspace of their own: [{ key, label, workspace, icon, class, command }]
    readonly property var apps: values.apps ?? []
    // The app behind `player`, so the media island can show its icon and start it
    readonly property var playerApp: player === "" ? null
        : apps.find(a => a.command.toLowerCase().includes(player.toLowerCase())) ?? null

    FileView {
        id: file
        path: Quickshell.env("SUKASHI_SETTINGS") || Quickshell.env("ISOLA_SETTINGS") || "/etc/sukashi/settings.json"
        blockLoading: true
        printErrors: false
    }
    // A live checkout can run before the machine has rebuilt.
    FileView {
        id: legacy
        path: file.path === "/etc/sukashi/settings.json" && !file.text() ? "/etc/isola/settings.json" : ""
        blockLoading: true
        printErrors: false
    }
}
