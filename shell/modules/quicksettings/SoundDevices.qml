// Audio devices for the quick settings: the default sink and source, and
// everything that could take their place.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Scope {
    id: snd

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n && n.isSink && !n.isStream && n.audio !== null)
    readonly property var sources: Pipewire.nodes.values.filter(n => n && !n.isSink && !n.isStream && n.audio !== null)
    PwObjectTracker { objects: snd.sinks.concat(snd.sources) }

    function name(n) { return n ? n.description || n.nickname || n.name || "?" : ""; }
    // Without what only tells variants apart: "(remote control and
    // 3.5mm) Analog Stereo"
    function shortName(n) { return name(n).replace(/\s*\(.*$/, "").replace(/\s+(Analog|Digital) (Stereo|Mono)$/, ""); }
    function use(n) {
        if (n.isSink) Pipewire.preferredDefaultAudioSink = n;
        else Pipewire.preferredDefaultAudioSource = n;
    }
}
