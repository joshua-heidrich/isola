// The state of the system: updates and the score of the newest audit. The
// parcel is the button for what is under way (update, pause, go on, restart);
// without an action it opens the System sheet, the shield its Security tab.
import QtQuick
import "../theme"
import "../services"
import "../tiles"
TileGroup {
    id: health
    required property var shell          // Bar.qml, takes the requests
    present: !shell.quickSettingsOpen    // they show all this themselves
    enabled: present
    HealthState { id: now; updater: health.shell.updater; auditor: health.shell.auditor }
    BoxTile {
        mode: now.mode; busy: now.busy; waiting: now.waiting; pausable: now.pausable
        activity: now.activity; count: now.count; steps: now.steps; step: now.step
        progress: now.progress; filling: now.filling; label: now.label
        hue: now.level < 0 ? (Theme.skin.tile?.hue ?? Theme.accent) : Theme.level(now.level)
        sat: mode === "unknown" ? 0.4 : 1
        onClicked: if (now.action !== "") now.updater.act(); else health.shell.systemRequested()
    }
    ShieldTile {
        score: now.score; next: now.next; alarm: now.alarm
        hue: now.scoreColor
        sat: now.latest ? 1 : 0.4
        onClicked: health.shell.securityRequested()
    }
}
