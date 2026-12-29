// An angle that runs up to `speed` (degrees a second) and coasts down again.
import QtQuick
QtObject {
    id: s
    property real speed: 0
    property real angle: 0
    property real now: 0
    property real inertia: 0.55          // seconds to get close to the speed
    property FrameAnimation clock: FrameAnimation {
        running: s.speed !== 0 || Math.abs(s.now) > 1
        onTriggered: {
            s.now += (s.speed - s.now) * Math.min(1, frameTime / s.inertia * 2);
            s.angle = (s.angle + s.now * frameTime) % 360;
        }
    }
}
