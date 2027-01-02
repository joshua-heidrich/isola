// Process table of the Activity sheet: sortable header, one row per process
// with its share of every vital (CPU, GPU, memory, disk, network) and the
// End pill behind the name on the selected row. What a process does not use
// steps back; what the kernel does not tell (disk, GPU and network of other
// users' processes) is a dash. On a narrow sheet only CPU, memory and the
// column that sorts are left. Pure view - the owner supplies the ListModel
// and selection state and reacts to the signals.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../theme"
import ".."
import "Format.js" as Fmt

ColumnLayout {
    id: table

    property var model: null
    property string sortKey: "cpu"
    property bool sortAsc: false
    property int selectedPid: -1
    property int armedPid: -1
    property int totalCount: 0
    property int visibleCount: 0
    property bool filtering: false
    signal sortClicked(string key)
    signal rowClicked(int pid)
    signal endClicked(int pid)

    spacing: 4

    // What is left below the last whole row
    readonly property real spare: Math.max(0, height - 34 - 2 * spacing - foot.implicitHeight - 6) % 48
    readonly property bool compact: width < 860
    readonly property var columns: [
        { key: "pid", label: "PID", w: 72 },
        { key: "cpu", label: "CPU", w: 80 },
        { key: "gpu", label: "GPU", w: 80 },
        { key: "mem", label: "MEMORY", w: 104 },
        { key: "disk", label: "DISK", w: 116 },
        { key: "net", label: "NETWORK", w: 116 }
    ].filter(c => !compact || c.key === "cpu" || c.key === "mem" || c.key === sortKey)
    function cell(key, v) {
        if (key === "pid") return String(v);
        if (v < 0) return "–";
        if (key === "mem") return Fmt.bytes(v);
        if (v === 0) return "0";
        return key === "cpu" || key === "gpu" ? v.toFixed(1) + "%" : Fmt.rate(v);
    }

    component HeaderCell: Item {
        id: hc
        property string key: ""
        property string label: ""
        property bool alignRight: false
        property int cellW: 0
        readonly property bool on: table.sortKey === key
        Layout.fillWidth: cellW === 0
        Layout.preferredWidth: cellW === 0 ? -1 : cellW
        implicitHeight: 34
        Text {
            anchors { verticalCenter: parent.verticalCenter; right: parent.right; left: parent.left }
            horizontalAlignment: hc.alignRight ? Text.AlignRight : Text.AlignLeft
            text: hc.label + (hc.on ? (table.sortAsc ? "  ↑" : "  ↓") : "")
            color: hc.on ? Theme.accent : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: 12; bold: true; letterSpacing: 2 }
        }
        HoverField { anchors.leftMargin: -10; anchors.rightMargin: -10; radius: Theme.pill; reach: 90 }
        MouseArea {
            anchors.fill: parent
            onClicked: table.sortClicked(hc.key)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        spacing: 16
        HeaderCell { key: "name"; label: "PROCESS" }
        Repeater {
            model: table.columns
            HeaderCell {
                required property var modelData
                key: modelData.key
                label: modelData.label
                alignRight: true
                cellW: modelData.w
            }
        }
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        // (milk: nothing to fade into, it ends with a whole row)
        Layout.bottomMargin: Theme.milk ? spare : 0
        snapMode: Theme.milk ? ListView.SnapToItem : ListView.NoSnap
        clip: true
        model: table.model
        boundsBehavior: Flickable.StopAtBounds
        spacing: 2
        reuseItems: false

        EdgeFade {
            parent: list
            z: 5
            flickable: list
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        }

        delegate: Rectangle {
            id: prow
            readonly property int glassRole: Plate.Dense
            required property int pid
            required property string name
            required property string user
            required property real cpu
            required property real mem
            required property real gpu
            required property real disk
            required property real net
            readonly property bool selected: table.selectedPid === pid
            readonly property bool armed: table.armedPid === pid
            width: list.width
            height: 46
            radius: Theme.slab(14)
            color: selected ? (Theme.milk ? Theme.card : Theme.veil(Theme.accent, 0.18))
                : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            HoverField { active: pHover.hovered && !prow.selected }
            HoverHandler { id: pHover }
            MouseArea {
                anchors.fill: parent
                onClicked: table.rowClicked(prow.pid)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 16
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    Text {
                        id: nameText
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width - (userText.visible ? userText.implicitWidth + 12 : 0)
                            - (prow.selected ? endPill.width + 12 : 0))
                        text: prow.name
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: prow.selected }
                        elide: Text.ElideRight
                    }
                    DimText {
                        id: userText
                        anchors.left: nameText.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: prow.user
                        visible: prow.user !== Quickshell.env("USER")
                        font.pixelSize: 13
                    }
                    // End pill: appears on the selected row, second click confirms
                    Plate {
                        id: endPill
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: endText.implicitWidth + 24
                        height: 30
                        radius: Theme.pill
                        color: prow.armed ? Theme.dangerFill
                            : Theme.veil(Theme.text, 0.10)
                        Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        opacity: prow.selected ? 1 : 0
                        scale: prow.selected ? 1 : 0.8
                        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        Behavior on scale { Spring { kind: "press" } }
                        HoverGlow { active: prow.selected && !prow.armed; tint: Theme.danger; strength: 0.5; reach: 80 }
                        Text {
                            id: endText
                            anchors.centerIn: parent
                            text: prow.armed ? "Sure?" : "End"
                            color: prow.armed ? Theme.dangerFg : Theme.text
                            font { family: Theme.font; pixelSize: 13; bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: prow.selected
                            onClicked: table.endClicked(prow.pid)
                        }
                    }
                }
                Repeater {
                    model: table.columns
                    Text {
                        required property var modelData
                        readonly property string key: modelData.key
                        readonly property bool on: key !== "pid" && table.sortKey === key
                        readonly property real v: prow[key]
                        Layout.preferredWidth: modelData.w
                        horizontalAlignment: Text.AlignRight
                        text: table.cell(key, v)
                        color: on ? Theme.text : Theme.textDim
                        opacity: v > 0 ? 1 : 0.4
                        Behavior on color { enabled: Theme.glide; ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        Behavior on opacity { enabled: Theme.glide; NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        font { family: Theme.font; pixelSize: Theme.fontCaption; bold: on }
                    }
                }
            }
        }
    }

    DimText {
        id: foot
        Layout.leftMargin: 18
        Layout.topMargin: 6
        text: table.filtering
            ? table.visibleCount + " of " + table.totalCount + " processes"
            : table.totalCount + " processes · ↑↓ select · End sends SIGTERM · network without UDP"
        font.pixelSize: 13
    }
}
