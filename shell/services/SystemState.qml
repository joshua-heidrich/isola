pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../theme"

// =============================================================================
// Shared system state, polled once for the whole shell:
//   - toggle units (night light = hyprsunset.service, caffeine = hypridle
//     stopped), CPU/RAM load, GPU load (busy weighted by clock), network
//     link (ethernet/wifi/none) and
//     bluetooth power - one long-running sh loop, tagged lines
//   - screen recording (capture.sh writes and removes
//     ~/.local/state/recording.start) - FileView + slow sanity poll
//   - bar weather line (Open-Meteo, coordinates + icon map shared with the
//     weather island)
//   - the media player (MPRIS; bar pill + media island)
//   - the AI provider (ai-provider.sh state file; launcher + quick settings)
//   - a running software update (system-update.py state file) or security
//     audit (reported by SecurityAudit.qml); the system pill's gear turns
//     while either works (systemBusy)
// =============================================================================
Singleton {
    id: root

    // ---- Toggle units ----
    property bool nightlightOn: false
    property bool caffeineOn: false   // hypridle stopped = stay awake

    // ---- Load ----
    property int cpu: 0
    property int mem: 0
    property int gpu: 0
    // "ethernet" | "wifi" | "none" (ethernet wins when both are up)
    property string netKind: "none"
    property string netName: ""        // connection name / SSID
    property bool netLimited: false    // linked, but no route to the internet (no ping test)
    property bool btOn: false
    property int btConnected: 0        // connected bluetooth devices

    // One shell loop every 3 s: CPU% from two /proc/stat samples, RAM% from
    // /proc/meminfo, GPU busy%, unit states - each as a tagged line
    Process {
        running: true
        command: ["sh", "-c",
            "pt=0; pi=0;\n"
            + "g=; gmax=;\n"
            + "while :; do\n"
            + "  read -r _ u n s i w q r st _ < /proc/stat;\n"
            + "  t=$((u+n+s+i+w+q+r+st)); id=$((i+w));\n"
            + "  if [ \"$pt\" -gt 0 ]; then dt=$((t-pt)); di=$((id-pi));\n"
            + "    [ \"$dt\" -gt 0 ] && echo \"CPU $(( 100*(dt-di)/dt ))\"; fi;\n"
            + "  pt=$t; pi=$id;\n"
            + "  echo \"MEM $(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf \"%d\", 100*(t-a)/t}' /proc/meminfo)\";\n"
            + "  [ -n \"$g\" ] && echo \"GPU $g\";\n"
            + "  systemctl --user is-active --quiet hyprsunset.service && echo NL1 || echo NL0;\n"
            + "  systemctl --user is-active --quiet hypridle.service && echo IL1 || echo IL0;\n"
            + "  d=$(nmcli -t -f TYPE,STATE,CONNECTION device status 2>/dev/null | grep ':connected:');\n"
            + "  l=$(printf '%s\\n' \"$d\" | grep -m1 '^ethernet:');\n"
            + "  [ -n \"$l\" ] || l=$(printf '%s\\n' \"$d\" | grep -m1 '^wifi:');\n"
            + "  echo \"NET ${l:-none}\";\n"
            + "  echo \"REACH $(nmcli -t -f CONNECTIVITY general 2>/dev/null)\";\n"
            + "  if bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then\n"
            + "    echo \"BT1 $(bluetoothctl devices Connected 2>/dev/null | grep -c .)\"; else echo BT0; fi;\n"
            + "  # GPU load = busy% weighted by the current clock: busy alone\n"
            + "  # counts any activity, even at the lowest DPM step (a desktop\n"
            + "  # repaint with glass shows 60% busy at 800 of 2100 MHz). Six\n"
            + "  # samples over the interval, averaged.\n"
            + "  gd=$(ls -d /sys/class/drm/card*/device 2>/dev/null | head -1);\n"
            + "  [ -z \"$gmax\" ] && gmax=$(grep -oE '[0-9]+Mhz' \"$gd/pp_dpm_sclk\" 2>/dev/null | tr -d Mhz | sort -n | tail -1);\n"
            + "  gs=0; gn=0; for _ in 1 2 3 4 5 6; do sleep 0.5;\n"
            + "    v=$(cat \"$gd/gpu_busy_percent\" 2>/dev/null); f=$(cat \"$gd\"/hwmon/hwmon*/freq1_input 2>/dev/null | head -1);\n"
            + "    if [ -n \"$v\" ] && [ -n \"$f\" ] && [ \"${gmax:-0}\" -gt 0 ]; then gs=$((gs + v * (f/1000000) / gmax)); gn=$((gn+1)); fi; done;\n"
            + "  [ \"$gn\" -gt 0 ] && g=$((gs/gn)) || g=;\n"
            + "done"]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                const sp = line.indexOf(" ");
                const tag = sp === -1 ? line : line.substring(0, sp);
                const v = sp === -1 ? NaN : parseInt(line.substring(sp + 1));
                if (tag === "CPU" && isFinite(v)) root.cpu = v;
                else if (tag === "MEM" && isFinite(v)) root.mem = v;
                else if (tag === "GPU" && isFinite(v)) root.gpu = v;
                else if (tag === "NL1") root.nightlightOn = true;
                else if (tag === "NL0") root.nightlightOn = false;
                else if (tag === "IL1") root.caffeineOn = false;
                else if (tag === "IL0") root.caffeineOn = true;
                else if (tag === "NET") {
                    // "ethernet:connected:Wired connection 1" or "none"
                    const parts = line.substring(sp + 1).split(":");
                    if (parts.length >= 3) {
                        root.netKind = parts[0] === "wifi" ? "wifi" : "ethernet";
                        root.netName = parts.slice(2).join(":");
                    } else {
                        root.netKind = "none";
                        root.netName = "";
                    }
                }
                else if (tag === "REACH") root.netLimited = ["none", "limited", "portal"].includes(line.substring(sp + 1));
                else if (tag === "BT1") { root.btOn = true; root.btConnected = isFinite(v) ? v : 0; }
                else if (tag === "BT0") { root.btOn = false; root.btConnected = 0; }
            }
        }
    }

    // ---- Screen recording ----
    property bool recOn: false
    property int recStart: 0          // epoch seconds of the recording start
    // Bridges the gap between "start" in the capture island and wf-recorder
    // actually running (slurp region picking): the pill pulses meanwhile
    property bool recPending: false
    property int nowSec: 0
    readonly property string recElapsed: {
        const s = Math.max(0, nowSec - recStart);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    function recKick() {
        recPending = true;
        recPendingTimeout.restart();
    }
    onRecOnChanged: if (recOn) recPending = false
    Timer { id: recPendingTimeout; interval: 20000; onTriggered: root.recPending = false }

    // The state file holds the start timestamp while a recording runs;
    // missing file = not recording
    FileView {
        id: recFile
        path: Quickshell.env("HOME") + "/.local/state/recording.start"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const v = parseInt(text().trim());
            if (isFinite(v) && v > 0) {
                root.recStart = v;
                root.recOn = true;
            } else {
                root.recOn = false;
            }
        }
        onLoadFailed: root.recOn = false
    }
    // Fast poll while the start is pending (slurp region picking may delay
    // the file's creation past the watcher)
    Timer {
        interval: 1000
        running: root.recPending
        repeat: true
        onTriggered: recFile.reload()
    }
    // Slow sanity poll while recording: capture.sh writes the recorder's pid
    // to recording.pid (wf-recorder runs under uwsm, so pgrep can never
    // match it) - a dead pid with a stale state file means the recording is
    // over. A missing pid file is not evidence either way.
    Process {
        id: recCheck
        command: ["sh", "-c",
            "p=$(cat \"$HOME/.local/state/recording.pid\" 2>/dev/null); "
            + "if [ -z \"$p\" ] || kill -0 \"$p\" 2>/dev/null; then echo 1; else echo 0; fi"]
        stdout: SplitParser {
            onRead: data => {
                if (data.trim() === "0") root.recOn = false;
                else recFile.reload();
            }
        }
    }
    Timer {
        interval: 5000
        running: root.recOn
        repeat: true
        onTriggered: recCheck.running = true
    }
    Timer {
        interval: 1000
        running: root.recOn
        repeat: true
        triggeredOnStart: true
        onTriggered: root.nowSec = Math.floor(Date.now() / 1000)
    }

    // ---- Weather (Open-Meteo) ----
    readonly property string weatherCity: Settings.weather?.city ?? ""
    readonly property string weatherLocation: Settings.weather
        ? "latitude=" + Settings.weather.latitude + "&longitude=" + Settings.weather.longitude : ""
    property string weatherText: ""     // "<icon> 21°" for the bar pill
    property bool weatherStale: false   // the last request failed
    // The same in parts, for the drawn bars: sunny partly cloud fog rain snow pour storm
    readonly property string weatherSky: ({ "󰖙": "sunny", "󰖕": "partly", "󰖐": "cloud", "󰖑": "fog", "󰖗": "rain", "󰖘": "snow", "󰖖": "pour", "󰖓": "storm" })[weatherText.split(" ")[0]] ?? "cloud"
    readonly property string weatherTemp: weatherText.split(" ")[1] ?? "–"

    function weatherIcon(code) {
        if (code === 0) return "󰖙";
        if (code <= 2) return "󰖕";
        if (code === 3) return "󰖐";
        if (code <= 48) return "󰖑";
        if (code <= 67) return "󰖗";
        if (code <= 77) return "󰖘";
        if (code <= 82) return "󰖖";
        return "󰖓";
    }

    function weatherDescribe(code) {
        if (code === 0) return "Clear";
        if (code <= 2) return "Partly cloudy";
        if (code === 3) return "Overcast";
        if (code <= 48) return "Fog";
        if (code <= 57) return "Drizzle";
        if (code <= 67) return "Rain";
        if (code <= 77) return "Snow";
        if (code <= 82) return "Rain showers";
        if (code <= 86) return "Snow showers";
        return "Thunderstorm";
    }

    Process {
        id: weatherProc
        command: ["curl", "-sf", "--max-time", "5",
            "https://api.open-meteo.com/v1/forecast?" + root.weatherLocation
            + "&current=temperature_2m,weather_code"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(text).current;
                    root.weatherText = root.weatherIcon(c.weather_code) + " "
                        + Math.round(c.temperature_2m) + "°";
                    root.weatherStale = false;
                } catch (e) { root.weatherStale = true; /* offline: keep the previous value */ }
            }
        }
    }
    Timer {
        interval: root.weatherStale ? 60 * 1000 : 15 * 60 * 1000
        running: root.weatherLocation !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    // ---- Media player (MPRIS) - browser tabs never count ----
    readonly property var player: {
        const names = p => ((p.desktopEntry || "") + " " + (p.identity || "")).toLowerCase();
        const list = Mpris.players.values.filter(p => Settings.player !== ""
            ? names(p).includes(Settings.player.toLowerCase())
            : !/firefox|chrom|brave|zen|vivaldi|opera|edge|epiphany|playerctld/.test(names(p)));
        return list.find(p => p.playbackState === MprisPlaybackState.Playing) ?? list[0] ?? null;
    }
    // Without the "- Remastered 2011" tail: it only pushes the name out
    readonly property string playerTitle: (player?.trackTitle ?? "")
        .replace(/\s+[-–(\[][^-–(\[]*\bremaster(ed)?\b.*$/i, "")
    readonly property bool playerPlaying:
        player !== null && player.playbackState === MprisPlaybackState.Playing

    // ---- AI provider (ai-provider.sh is the single writer) ----
    readonly property var aiProviders: ["claude", "chatgpt", "google", "openrouter"]
    // Product names (launcher: "New chat with Claude") vs. vendor names on
    // the quick settings tiles
    readonly property var aiProviderNames: ({ claude: "Claude", chatgpt: "ChatGPT", google: "Gemini", openrouter: "OpenCode" })
    readonly property var aiProviderVendors: ({ claude: "Anthropic", chatgpt: "OpenAI", google: "Google", openrouter: "OpenCode" })
    readonly property var aiProviderLogos: ({
        claude: Qt.resolvedUrl("../assets/claude.svg"),
        chatgpt: Qt.resolvedUrl("../assets/openai.svg"),
        google: Qt.resolvedUrl("../assets/google.svg")
    })
    property string aiProvider: "claude"
    readonly property string aiProviderName: aiProviderNames[aiProvider] ?? "Claude"

    function setAiProvider(p) {
        if (!aiProviders.includes(p)) return;
        aiProvider = p;   // optimistic; the state file confirms
        Quickshell.execDetached([Theme.scripts + "/ai-provider.sh", "set", p]);
    }

    FileView {
        path: Theme.stateDir + "/ai-provider"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const t = text().trim();
            if (root.aiProviders.includes(t)) root.aiProvider = t;
        }
        onLoadFailed: {}
    }

    // ---- Software update (system-update.py run, started from quick settings) ----
    // The run rewrites its state file (atomically, so no inotify watch)
    // with a heartbeat at least every 0.4 s; a beat older than a minute
    // means it died. Polled every 3 s - a cheap read of a small file.
    readonly property var updatePhases: ["fetching", "evaluating", "building", "scanning", "fixing", "auth", "installing", "flatpak", "finishing"]
    property bool updateBusy: false
    // Written by SecurityAudit.qml (Binding) while an audit runs
    property bool auditBusy: false
    // Anything the system pill's gear should turn for
    readonly property bool systemBusy: updateBusy || auditBusy

    FileView {
        id: updateFile
        path: Theme.stateDir + "/system-update.json"
        printErrors: false
        onLoaded: {
            let st = {};
            try { st = JSON.parse(text()); } catch (e) {}
            root.updateBusy = root.updatePhases.includes(st.phase)
                && Date.now() / 1000 - (st.beat || 0) < 60;
        }
        onLoadFailed: root.updateBusy = false
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: updateFile.reload()
    }
}
