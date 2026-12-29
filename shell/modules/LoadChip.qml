// Small status next to a heading: a turning arc while fresh data is on its
// way, and in amber how old the shown data is when it could not be fetched
// (a click tries again). Nothing when all is well.
import QtQuick
import QtQuick.Shapes
import "../theme"

Item {
    id: chip

    property bool loading: false
    property bool failed: false
    property real since: 0              // epoch of the data on display, 0 = none
    property bool showAge: true
    property bool offline: false        // no network at all, else: not reachable
    signal retry()

    // What it shows: kept while it fades out, so the end of loading never
    // flashes a warning
    property bool turning: true
    onLoadingChanged: if (loading) turning = true; else if (failed) turning = false
    onFailedChanged: if (failed && !loading) turning = false

    readonly property color warn: Theme.level(0.6)
    // "14:02", with the day when it is not from today
    readonly property string stamp: {
        if (!since) return "";
        const d = new Date(since * 1000), today = new Date().toDateString() === d.toDateString();
        return Qt.formatDateTime(d, today ? "HH:mm" : "d MMM, HH:mm");
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    opacity: loading || failed ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

    HoverField { active: retryArea.containsMouse; anchors.margins: -8; radius: Theme.pill; reach: 90 }
    Row {
        id: row
        spacing: 8
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            Shape {
                anchors.fill: parent
                visible: chip.turning
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.accent
                    strokeWidth: 2.5
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 8; centerY: 8; radiusX: 6.5; radiusY: 6.5; startAngle: -90; sweepAngle: 250 }
                }
                RotationAnimation on rotation { running: chip.turning && chip.visible; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            }
            Text {
                anchors.centerIn: parent
                visible: !chip.turning
                text: chip.offline ? "󰤮" : "󰀦"
                color: chip.warn
                font { family: Theme.font; pixelSize: 16 }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.turning ? (chip.since ? "Updating" : "Loading")
                : (chip.offline ? "Offline" : "Not reachable") + (chip.stamp && chip.showAge ? "  ·  as of " + chip.stamp : "")
            color: chip.turning ? Theme.textDim : chip.warn
            font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true }
        }
    }
    MouseArea {
        id: retryArea
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        enabled: chip.failed && !chip.loading
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.retry()
    }
}
