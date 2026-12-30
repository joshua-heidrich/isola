// =============================================================================
// Capture island (Dynamic Island from the bar's capture segment).
// Apple-style capture deck: two big mode tiles, drawn screen pictograms for
// the scope, the quality as a segmented control and one iconic ring button whose core
// morphs with the mode (red = record, light = shutter). Backend: capture.sh;
// a recording start arms SystemState.recPending so the bar pill pulses.
// Enter starts, Tab flips the mode, Escape closes (IslandPanel).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"
import "../scenes"
import "../services"

IslandPanel {
    id: cap
    sign: "capture"
    scene: Component { CaptureScene { panel: cap } }

    panelWidth: 520
    // Neighboring system pill sits to the right - grow left instead
    expandLeft: true
    panelHeight: capCol.implicitHeight + 40
    cascade: capCol
    focusTarget: content

    property string mode: "record"        // "shot" | "record"
    property string scope: "full"         // "full" | "region"
    property string quality: "compressed" // "compressed" | "source"

    readonly property string summary:
        (mode === "record" ? "Recording" : "Screenshot")
        + "  ·  " + (scope === "full" ? "full screen" : "region")
        + "  ·  " + (quality === "compressed"
            ? (mode === "record" ? "mp4" : "jpg")
            : (mode === "record" ? "lossless" : "png"))

    function start() {
        close();
        if (mode === "record") SystemState.recKick();
        Quickshell.execDetached([Theme.scripts + "/capture.sh", mode, scope, quality]);
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) cap.start();
            else if (ev.key === Qt.Key_Tab)
                cap.mode = cap.mode === "record" ? "shot" : "record";
            else return;
            ev.accepted = true;
        }

        // Big mode tile: icon + label, accent fill when chosen, spring on tap
        component ModeTile: Plate {
            id: mt
            property string icon: ""
            property string label: ""
            property bool on: false
            signal clicked()
            Layout.fillWidth: true
            implicitHeight: Theme.liquid ? 112 : 96
            radius: Theme.cardRadius
            color: mt.on ? Theme.fill
                : Theme.veil(Theme.textDim, 0.08)
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            scale: mtArea.pressed ? 0.95 : 1
            Behavior on scale { Spring { kind: "press" } }

            readonly property bool glyphic: Theme.skin.glyphic ?? false
            emblem: glyphic ? icon : ""; near: mtArea.containsMouse
            HoverCard { onAccent: mt.on; reach: 150 }

            ColumnLayout {
                anchors.centerIn: mt.glyphic ? undefined : parent
                x: 20; y: parent.height - height - 14      // at the foot, over the emblem
                spacing: 6
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !mt.glyphic
                    text: mt.icon
                    color: mt.on ? Theme.accentFg : Theme.idle
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.liquid ? 52 : 28 }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: mt.label
                    color: mt.on ? Theme.accentFg : mt.glyphic ? Theme.text : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: mt.glyphic ? Theme.islandFontSize : Theme.fontCaption; bold: mt.on || mt.glyphic }
                }
            }
            MouseArea {
                id: mtArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: mt.clicked()
            }
        }

        // Scope pictogram: a drawn little monitor - fully filled, or with a
        // small selection rect in the corner
        component ScopePick: Item {
            id: sp
            property bool region: false
            property bool on: false
            property string label: ""
            signal clicked()
            Layout.fillWidth: true
            implicitHeight: 92
            scale: spArea.pressed ? 0.93 : 1
            Behavior on scale { Spring { kind: "press" } }

            Plate {
                anchors.fill: parent
                radius: Theme.cardRadius
                color: Theme.veil(Theme.textDim, 0.08)
                HoverCard { watch: sp; reach: 150 }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 8

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 56
                    implicitHeight: 36

                    Rectangle {   // the screen outline
                        anchors.fill: parent
                        radius: 8
                        color: "transparent"
                        border.width: 2
                        border.color: sp.on ? Theme.accent
                            : Theme.clearType ? Theme.textDim : Theme.veil(Theme.textDim, 0.55)
                        Behavior on border.color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {   // full: everything is captured
                        visible: !sp.region
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: 4
                        color: sp.on ? Theme.accent
                            : Theme.clearType ? Theme.textDim : Theme.veil(Theme.textDim, 0.3)
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {   // region: a small selection in the corner
                        visible: sp.region
                        width: 24
                        height: 15
                        radius: 3
                        anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
                        color: sp.on ? Theme.accent
                            : Theme.clearType ? Theme.textDim : Theme.veil(Theme.textDim, 0.3)
                        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: sp.label
                    color: sp.on ? Theme.text : Theme.textDim
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 5; bold: sp.on }
                }
            }
            MouseArea {
                id: spArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: sp.clicked()
            }
        }

        ColumnLayout {
            id: capCol
            anchors { top: parent.top; left: parent.left; right: parent.right }
            anchors.margins: 20
            spacing: 14

            Eyebrow { Layout.leftMargin: 4; text: "CAPTURE" }

            // ---- Mode: two big tiles ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                ModeTile {
                    icon: "󰄀"; label: "Screenshot"
                    on: cap.mode === "shot"
                    onClicked: cap.mode = "shot"
                }
                ModeTile {
                    icon: "󰕧"; label: "Recording"
                    on: cap.mode === "record"
                    onClicked: cap.mode = "record"
                }
            }

            // ---- Scope: drawn pictograms ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                ScopePick {
                    label: "Full screen"
                    on: cap.scope === "full"
                    onClicked: cap.scope = "full"
                }
                ScopePick {
                    region: true
                    label: "Region"
                    on: cap.scope === "region"
                    onClicked: cap.scope = "region"
                }
            }

            // ---- Quality ----
            SegmentedPill {
                Layout.fillWidth: true
                implicitHeight: 48
                options: [{ key: "compressed", label: "Compressed" }, { key: "source", label: "Source quality" }]
                current: cap.quality
                onPicked: key => cap.quality = key
            }

            // ---- The ring button: red core = record, light core = shutter ----
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 10
                implicitWidth: 84
                implicitHeight: 84
                scale: goArea.pressed ? 0.92 : (goArea.containsMouse ? 1.05 : 1)
                Behavior on scale { Spring { kind: "press" } }

                Rectangle {   // the ring
                    anchors.fill: parent
                    radius: Theme.pill
                    color: "transparent"
                    border.width: 3
                    border.color: goArea.containsMouse ? Theme.text
                        : Theme.liquid ? Theme.textDim : Theme.veil(Theme.textDim, 0.55)
                    Behavior on border.color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                }
                Plate {   // the core morphs with the mode
                    anchors.centerIn: parent
                    width: 64
                    height: 64
                    radius: Theme.pill
                    color: cap.mode === "record" ? Theme.danger : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: cap.mode === "shot" ? "󰄀" : ""
                        // Opaque scheme base on the ink-colored core
                        color: Theme.base
                        font { family: Theme.font; pixelSize: 26 }
                        opacity: cap.mode === "shot" ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                    }
                }
                MouseArea {
                    id: goArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: cap.start()
                }
            }

            // ---- Composed summary caption ----
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 2
                text: cap.summary
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.islandFontSize - 5 }
            }
        }
    }
}
