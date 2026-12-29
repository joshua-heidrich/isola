// =============================================================================
// Calendar scene: the time leaves the bar and becomes as large as the desk. Under
// it the chosen day and what is on it, beside it the month. The day in the month
// that is chosen carries a stroke; what has passed is thin.
// =============================================================================
import QtQuick
import "../theme"
import "../liquid"
import "../modules"

Scene {
    id: s
    readonly property var d: panel
    readonly property real side: 0.075 * w
    readonly property bool today: d.selectedDate === d.todayIso
    readonly property date chosen: new Date((d.selectedDate || d.todayIso) + "T12:00:00")

    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Left) d.prevMonth();
        else if (ev.key === Qt.Key_Right) d.nextMonth();
        else if (ev.key === Qt.Key_Home) d.goToday();
        else if (ev.key === Qt.Key_Escape) d.close();
        else return;
        ev.accepted = true;
    }

    // ---- The time ----
    Flight {
        id: hero
        x: s.side; y: 380
        width: time.width; height: time.height
        Clockwork { id: time; size: 0.188 * s.w; text: Qt.formatDateTime(s.d.now, "HH:mm") }
    }

    // ---- The day ----
    Rise {
        id: day
        x: s.side + 12; y: hero.y + hero.height + 96
        Row {
            spacing: 48
            Morph { text: s.d.weekday(s.d.selectedDate); color: Theme.text; font { family: Theme.font; pixelSize: 88; weight: Font.ExtraBold; letterSpacing: -4 } }
            Morph { text: Qt.locale("en_US").toString(s.chosen, "d MMMM"); color: Theme.textDim; font { family: Theme.font; pixelSize: 88; weight: Font.ExtraBold; letterSpacing: -4 } }
        }
    }
    Column {
        id: agenda
        x: s.side + 12; y: day.y + 176
        width: 0.46 * s.w
        spacing: 30
        Repeater {
            model: s.d.dayEvents.slice(0, 6)
            Rise {
                id: ev
                required property var modelData
                readonly property bool next: s.d.nextTime !== "" && modelData.time === s.d.nextTime
                readonly property bool past: s.today && !modelData.allDay && !next && modelData.time < Qt.formatDateTime(s.d.now, "HH:mm")
                depth: 0.6
                width: agenda.width; height: 56
                Word { id: at; width: 190; anchors.verticalCenter: parent.verticalCenter; text: ev.modelData.allDay ? "all day" : ev.modelData.time; size: 40; dim: !ev.next; tone: ev.next ? Theme.accent : Theme.text }
                Word {
                    anchors { left: at.right; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, parent.width - 190 - (hint.visible ? hint.implicitWidth + 30 : 0))
                    text: ev.modelData.title; size: 40; dim: ev.past
                    Word {
                        id: hint
                        anchors { left: parent.right; leftMargin: 30; verticalCenter: parent.verticalCenter }
                        visible: text !== ""
                        text: ev.next ? s.d.nextIn : ev.modelData.dayCount > 1 ? ev.modelData.dayIdx + " of " + ev.modelData.dayCount : ""
                        size: 28; dim: true
                    }
                }
            }
        }
        // An empty day is only called empty when Google said so
        Rise {
            present: s.d.dayEvents.length === 0
            depth: 0.6
            height: 56; width: agenda.width
            Word {
                size: 40; dim: true
                text: s.d.failure === 3 ? "No Google account connected" : s.d.failure === 5 ? "Google wants you to sign in again"
                    : s.d.known ? (s.d.loading ? "Nothing so far" : "Nothing planned")
                    : s.d.loading ? "Looking it up" : s.d.offline ? "No connection" : "Google Calendar is not reachable"
            }
            Touch { enabled: s.d.failure !== 0; onClicked: s.d.reload() }
        }
        Rise {
            present: s.d.failure !== 0 && s.d.known && !s.d.loading
            depth: 0.6
            width: agenda.width; height: 40
            Word { size: 28; dim: true; tone: Theme.level(0.6); text: "Last seen " + Qt.formatDateTime(new Date(1000 * s.d.since), "d.M. HH:mm") }
        }
    }

    // ---- The month ----
    Item {
        id: month
        readonly property real cw: 0.0465 * s.w
        readonly property real ch: 138
        readonly property int lead: (new Date(s.d.viewYear, s.d.viewMonth, 1).getDay() + 6) % 7
        readonly property int days: new Date(s.d.viewYear, s.d.viewMonth + 1, 0).getDate()
        x: s.w - s.side - width; y: 366
        width: 7 * cw; height: 260 + 6 * ch

        Rise {
            width: parent.width; height: 90
            Item {
                id: monthName
                x: 0.5 * month.cw - 22
                width: name.implicitWidth; height: 90
                Morph { id: name; text: Qt.locale("en_US").monthName(s.d.viewMonth); color: Theme.text; font { family: Theme.font; pixelSize: 64; weight: Font.ExtraBold; letterSpacing: -3 } }
                Touch { of: name; enabled: !s.today; onClicked: s.d.goToday() }
            }
            Word { anchors { left: monthName.right; leftMargin: 24 } text: s.d.viewYear; size: 64; dim: true }
            Sign { x: parent.width - 0.5 * month.cw - width / 2; y: 6; glyph: "󰅂"; size: 64; on: false; onClicked: s.d.nextMonth() }
            Sign { x: parent.width - 1.5 * month.cw - width / 2; y: 6; glyph: "󰅁"; size: 64; on: false; onClicked: s.d.prevMonth() }
        }
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Rise {
                required property string modelData
                required property int index
                depth: 0.5
                x: index * month.cw; y: 140; width: month.cw; height: 40
                Word { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData; size: 28; dim: true }
            }
        }
        Item {
            id: grid
            y: 220
            width: parent.width
            opacity: 1 - Math.abs(s.d.turn)
            transform: Translate { x: 160 * s.d.turn }

            // Under the chosen day; both ends follow on their own
            Rise {
                depth: 1.6
                readonly property int cell: month.lead + Number(s.d.selectedDate.slice(8)) - 1
                x: (cell % 7 + 0.5) * month.cw - width / 2
                y: Math.floor(cell / 7) * month.ch + 88
                width: 52; height: 8
                Behavior on x { Spring { kind: "glide" } }
                Behavior on y { Spring { kind: "glide" } }
                Rectangle { anchors.fill: parent; radius: 4; color: Theme.accent }
            }
            Repeater {
                model: month.days
                Rise {
                    id: cell
                    required property int index
                    readonly property int day: index + 1
                    readonly property string iso: s.d.viewYear + "-" + s.d.pad(s.d.viewMonth + 1) + "-" + s.d.pad(day)
                    readonly property bool now: iso === s.d.todayIso
                    readonly property bool picked: iso === s.d.selectedDate
                    readonly property int many: s.d.known ? s.d.eventDays[iso] ?? 0 : 0
                    x: ((month.lead + index) % 7) * month.cw
                    y: Math.floor((month.lead + index) / 7) * month.ch
                    width: month.cw; height: 100
                    Item {
                        id: cellBody
                        anchors.fill: parent
                        Word {
                            anchors.centerIn: parent
                            text: cell.day
                            size: 56
                            tone: cell.now ? Theme.accent : Theme.text
                            dim: cell.iso < s.d.todayIso && !cell.picked
                            scale: cell.now ? 1.3 : 1
                        }
                        // What is on that day, as beads
                        Row {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
                            spacing: 8
                            opacity: cell.picked ? 0 : 1
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Repeater { model: Math.min(3, cell.many); Rectangle { width: 11; height: 11; radius: 6; color: Theme.text } }
                        }
                    }
                    Touch { of: cellBody; room: 0; near: 1.2; onClicked: s.d.selectedDate = cell.iso }
                }
            }
        }
    }
}
