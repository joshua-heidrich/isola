// Half out of the sleeve of a song: a gas giant, its moon on the way round.
import QtQuick
import "../tiles"
Item {
    property Item tile
    property real angle
    width: 42; height: 42
    // Drawn once: only the moon moves while a song plays
    Item { width: 42; height: 42; layer { enabled: true; smooth: true; textureSize: Qt.size(168, 168) }
        Ball { x: 21; y: 21; r: 19; kind: 6; air: false; night: 0.6 } }
    Rectangle { x: 21 + 21 * Math.cos(parent.angle * Math.PI / 180) - 2.4; y: 21 + 21 * Math.sin(parent.angle * Math.PI / 180) - 2.4; width: 4.8; height: 4.8; radius: 2.4; color: "#e8f0fa" }
}
