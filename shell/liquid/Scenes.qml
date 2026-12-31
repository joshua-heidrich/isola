// =============================================================================
// Glass look: how many scenes are open. Going from one straight to the next, the
// figure of the old one does not fly home through the new one's (Flight.qml).
// =============================================================================
pragma Singleton
import QtQuick

QtObject {
    property int open: 0
    property real left: 0       // when the last one made room for another
    property real closed: 0     // when the last one closed, for whatever reason
    // Milk: the open sheet makes room for another one. Its milk stays until that of the next one is there: from
    // sheet to sheet only what is on them changes, the desk does not show through (Arrival.qml, Linger.qml)
    property bool handing: false
    property real pictures: 1                       // how much of the pictures of an open sheet is there: a frame comes with its own
    property Timer late: Timer { interval: 900; running: Scenes.handing; onTriggered: Scenes.handing = false }
    property var body: null                         // the island that is open right now (IslandPanel.qml)
}
