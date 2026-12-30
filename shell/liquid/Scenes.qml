// =============================================================================
// Glass look: how many scenes are open. Going from one straight to the next, the
// figure of the old one does not fly home through the new one's (Flight.qml). Milk: from where
// what opens sets out.
// =============================================================================
pragma Singleton
import QtQuick

QtObject {
    property int open: 0
    property real left: 0       // when the last one made room for another
    property real closed: 0     // when the last one closed, for whatever reason
    // Milk: where a sheet was called from, in parts of the screen: its milk runs out from there (Arrival.qml)
    property point from: Qt.point(0.5, 0.5)
    property point pointer: Qt.point(0.5, 0.5)      // on the sheet that is open
    property var body: null                         // the island that is open right now (IslandPanel.qml)
}
