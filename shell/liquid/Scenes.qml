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
}
