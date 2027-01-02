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
    // As on the slider, one wheel detent is five percentage points.
    // The bar never adds amplification. A boosted sink can still step down.
    function adjustOutput(delta) {
        const audio = sink?.audio;
        if (!audio || !delta) return;
        const level = Math.max(0, Math.min(Math.max(1, audio.volume), audio.volume + delta / 2400));
        audio.volume = level;
        if (delta > 0) audio.muted = false;
    }
    function use(n) {
        if (!n?.audio) return;
        if (n.isSink) Pipewire.preferredDefaultAudioSink = n;
        else Pipewire.preferredDefaultAudioSource = n;
    }
}
