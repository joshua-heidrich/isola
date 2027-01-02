// Network and Bluetooth state for the quick settings: polls nmcli and
// bluetoothctl on refresh(), runs the actions and re-reads afterwards.
// Pure data; the tiles and pages (NetPage, BluetoothPage) draw it.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: net

    // ---- Network ----
    property bool wifiEnabled: false
    property bool wifiAvailable: false
    // A Wi-Fi switch must never look like it disconnects a wired link.
    readonly property bool wifiRow: wifiAvailable && !netLines.some(l => l.wired)
    property bool netKnown: false // nmcli has answered at least once
    property var netLines: []     // [{ icon, label }] - active connections
    readonly property string netSummary: netLines.length > 0 ? netLines.map(l => l.label).join(" · ")
        : netKnown ? "Not connected" : "Checking…"

    // ---- Bluetooth ----
    property bool btKnown: false  // bluetoothctl has answered at least once
    property bool btAvailable: true
    property bool btPowered: false
    property var btDevices: []    // [{ mac, name, connected }]
    property string btBusyMac: "" // device currently connecting/disconnecting
    readonly property string btSummary: {
        if (!btKnown) return "Checking…";
        if (!btAvailable) return "Unavailable";
        if (!btPowered) return "Off";
        const con = btDevices.filter(d => d.connected).map(d => d.name);
        return con.length > 0 ? con.join(" · ") : "No device";
    }

    function refresh() {
        netProc.running = true;
        btProc.running = true;
    }

    // Radios settle a moment after their command returned
    Timer { id: refreshSoon; interval: 900; onTriggered: net.refresh() }
    function setWifi(on) {
        wifiEnabled = on;    // optimistic
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        refreshSoon.restart();
    }
    function setBluetooth(on) {
        btPowered = on;      // optimistic
        Quickshell.execDetached(["bluetoothctl", "power", on ? "on" : "off"]);
        refreshSoon.restart();
    }
    // Busy until bluetoothctl is done with it, however long that takes
    function toggleDevice(dev) {
        if (linkProc.running) return;
        btBusyMac = dev.mac;
        linkProc.command = ["timeout", "20", "bluetoothctl", dev.connected ? "disconnect" : "connect", dev.mac];
        linkProc.running = true;
    }
    Process {
        id: linkProc
        onExited: { net.btBusyMac = ""; net.refresh(); }
    }

    Process {
        id: netProc
        command: ["sh", "-c",
            "export LC_ALL=C; nmcli -t -f TYPE,STATE,CONNECTION device status 2>/dev/null; echo \"RADIO:$(nmcli radio wifi 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = [];
                let wifi = false;
                for (const line of text.split("\n")) {
                    if (line.startsWith("RADIO:")) {
                        net.wifiEnabled = line.includes("enabled");
                        continue;
                    }
                    const f = line.split(":");
                    if (f[0] === "wifi" && f[1] !== "unmanaged") wifi = true;
                    if (f.length < 3 || f[1] !== "connected") continue;
                    if (f[0] === "ethernet") lines.push({ icon: "󰈀", label: "Wired", wired: true });
                    else if (f[0] === "wifi") lines.push({ icon: "󰖩", label: f.slice(2).join(":") });
                }
                net.wifiAvailable = wifi;
                net.netLines = lines;
                net.netKnown = true;
            }
        }
    }

    Process {
        id: btProc
        command: ["sh", "-c",
            "bluetoothctl show 2>/dev/null | grep -m1 'Powered:'; echo '--DEV--'; "
            + "bluetoothctl devices 2>/dev/null; echo '--CON--'; bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const conn = {}, devs = [];
                let section = "";
                for (const line of text.split("\n")) {
                    if (line.startsWith("--DEV--")) { section = "dev"; continue; }
                    if (line.startsWith("--CON--")) { section = "con"; continue; }
                    const m = line.match(/^Device ([0-9A-F:]{17}) (.+)$/);
                    if (!m) continue;
                    if (section === "con") conn[m[1]] = true;
                    else devs.push({ mac: m[1], name: m[2] });
                }
                net.btAvailable = text.includes("Powered:");
                net.btPowered = text.includes("Powered: yes");
                // Connected ones first
                net.btDevices = devs.map(d => ({ mac: d.mac, name: d.name, connected: conn[d.mac] === true }))
                    .sort((a, b) => b.connected - a.connected);
                net.btKnown = true;
            }
        }
    }
}
