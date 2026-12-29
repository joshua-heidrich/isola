// What AI is connected and what it was asked (ai-status.py), for the AI tab
// of the System sheet
import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../services"

Scope {
    id: ai

    property var providers: []      // [{key, vendor, tool, version, installed, signedIn, account, model}]
    property var scan: null         // {model, alias, days, requests, failed, cost, recent}
    readonly property bool loaded: scan !== null
    readonly property int connected: providers.filter(p => p.signedIn).length

    // The scan always asks Claude Code, whichever provider the chats use
    readonly property var scanner: providers.find(p => p.key === "claude") ?? null
    readonly property bool scanReady: scanner !== null && scanner.signedIn === true
    readonly property string scanModel: scan ? name(scan.model || scan.alias) : ""

    function refresh() { reader.running = true; }
    Component.onCompleted: refresh()

    // "claude-haiku-5-5" -> "Claude Haiku 5.5", "openrouter/deepseek/x" -> "x"
    function name(model) {
        const last = model.split("/").pop();
        const m = /^(?:claude-)?(haiku|sonnet|opus|fable)(?:-(\d+)(?:-(\d{1,2}))?)?(?:-\d{8})?$/.exec(last);
        if (!m) return last;
        return "Claude " + m[1][0].toUpperCase() + m[1].slice(1) + (m[2] ? " " + m[2] + (m[3] ? "." + m[3] : "") : "");
    }
    function state(p) {
        return !p.installed ? "Not installed"
            : p.signedIn === true ? (p.account !== "" ? "Connected  ·  " + p.account : "Connected")
            : p.signedIn === false ? "Not signed in" : "No answer";
    }

    Process {
        id: reader
        command: ["python3", Theme.scripts + "/ai-status.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    ai.providers = d.providers;
                    ai.scan = d.scan;
                } catch (e) { console.warn("ai: no status:", e); }
            }
        }
    }
}
