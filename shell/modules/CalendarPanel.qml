// =============================================================================
// Calendar island (Dynamic Island from the clock pill in the bar center).
// The month on the left, the agenda of the selected day on the right: Google
// Calendar through GNOME Online Accounts + Calendar API.
// Clicking a day filters the list; today is preselected.
// All-day events sit as chips above the timed list (multi-day ones with
// "Day n of m"), timed events below in the column view.
// An empty day is only called empty when Google said so: until then the
// agenda is a skeleton, and without a connection it says that and shows what
// was known last, with its age. Retries by itself while it is open.
// Left/Right switch months, Home goes back to today; Escape closes (IslandPanel).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"
import "../scenes"

IslandPanel {
    id: cal
    sign: "calendar"
    scene: Component { CalendarScene { panel: cal } }

    panelWidth: Theme.islandWide
    cascade: daySide
    // Height follows the longer side: month grid or the day's events
    panelHeight: Math.min(1200, calContent.implicitHeight + 42)
    focusTarget: content

    onAboutToOpen: {
        now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        selectedDate = todayIso;
        reload();
    }

    // Displayed month
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()

    // Selected day (ISO); the agenda list shows this day only
    property string selectedDate: ""

    // Agenda data
    // { date: "yyyy-MM-dd", time, title, allDay, dayIdx, dayCount }
    // Multi-day all-day events arrive once per day they cover (see gcal-agenda.py)
    property var events: []
    property var eventDays: ({})     // "yyyy-MM-dd" -> number of events

    // ---- How much of this can be trusted ----
    property bool loading: false
    property int failure: 0          // exit code of the last try, 0 = fine
    property real since: 0           // epoch of the events on display
    property string knownFrom: ""    // days those events cover
    property string knownTo: ""
    readonly property string firstDay: viewYear + "-" + pad(viewMonth + 1) + "-01"
    readonly property string lastDay: viewYear + "-" + pad(viewMonth + 1) + "-" + pad(new Date(viewYear, viewMonth + 1, 0).getDate())
    // The displayed month is covered (Google was asked for it, now or before)
    readonly property bool known: since > 0 && firstDay >= knownFrom && lastDay <= knownTo
    readonly property bool offline: failure === 4 && SystemState.netKind === "none"

    readonly property var dayEvents: known ? events.filter(e => e.date === selectedDate) : []
    // All-day events sit above the timed list as chips, timed ones keep the clock column
    readonly property var allDayEvents: dayEvents.filter(e => e.allDay)
    readonly property var timedEvents: dayEvents.filter(e => !e.allDay)

    function pad(n) { return (n < 10 ? "0" : "") + n; }

    function prettyDate(iso) {
        if (!iso) return "";
        const d = new Date(iso + "T12:00:00");
        // The heading already names any day but today
        return d.toLocaleDateString(Qt.locale("en_US"), iso === todayIso ? "dddd, MMMM d" : "MMMM d, yyyy");
    }
    function weekday(iso) {
        return iso ? new Date(iso + "T12:00:00").toLocaleDateString(Qt.locale("en_US"), "dddd") : "";
    }

    // "Tomorrow", "In 12 days", "3 weeks ago"
    function fromToday(iso) {
        if (!iso) return "";
        const n = Math.round((new Date(iso + "T12:00:00") - new Date(todayIso + "T12:00:00")) / 86400000), a = Math.abs(n);
        if (a === 1) return n > 0 ? "Tomorrow" : "Yesterday";
        const [count, unit] = a < 21 ? [a, "days"] : a < 60 ? [Math.round(a / 7), "weeks"] : [Math.round(a / 30.4), "months"];
        return n > 0 ? "In " + count + " " + unit : count + " " + unit + " ago";
    }

    // ---- Now: moves on while the island is open ----
    property date now: new Date()
    Timer { interval: 20000; repeat: true; running: cal.shown; onTriggered: cal.now = new Date() }
    readonly property string todayIso: now.getFullYear() + "-" + pad(now.getMonth() + 1) + "-" + pad(now.getDate())
    // Today's next event: when it starts, and how long until then
    readonly property string nextTime: {
        if (selectedDate !== todayIso) return "";
        const hm = pad(now.getHours()) + ":" + pad(now.getMinutes());
        return timedEvents.map(e => e.time).filter(t => t > hm).sort()[0] ?? "";
    }
    readonly property string nextIn: {
        if (nextTime === "") return "";
        const [h, m] = nextTime.split(":").map(Number);
        const mins = h * 60 + m - now.getHours() * 60 - now.getMinutes();
        return "in " + (mins >= 60 ? Math.floor(mins / 60) + " h " : "") + (mins % 60 || mins < 60 ? mins % 60 + " min" : "");
    }

    // ---- Turning the page: -1 / 1 off to a side, 0 in place ----
    property real turn: 0
    NumberAnimation {
        id: turning
        target: cal
        property: "turn"
        to: 0
        duration: 260
        easing.type: Easing.OutCubic
    }
    function turnFrom(side) { turning.stop(); turn = side; turning.start(); }
    function goToday() {
        const back = viewYear * 12 + viewMonth - now.getFullYear() * 12 - now.getMonth();
        selectedDate = todayIso;
        if (back === 0) return;
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        turnFrom(back > 0 ? -1 : 1);
        reload();
    }

    function reload() {
        loading = true;
        // Still busy with another month: the exit handler starts over
        if (agendaProc.running) return;
        const last = new Date(viewYear, viewMonth + 2, 0);
        agendaProc.from = firstDay;
        agendaProc.to = last.getFullYear() + "-" + pad(last.getMonth() + 1) + "-" + pad(last.getDate());
        agendaProc.running = true;
    }
    // While it is open: again every 15 s, and as soon as the network is back
    Timer {
        interval: 15000
        running: cal.shown && cal.failure === 4 && !cal.loading
        repeat: true
        onTriggered: cal.reload()
    }
    Connections {
        target: SystemState
        function onNetKindChanged() { if (cal.shown && cal.failure === 4 && SystemState.netKind !== "none") cal.reload(); }
    }

    function prevMonth() {
        if (--viewMonth < 0) { viewMonth = 11; viewYear--; }
        // The month today is in opens on today
        selectedDate = viewYear === now.getFullYear() && viewMonth === now.getMonth()
            ? todayIso : viewYear + "-" + pad(viewMonth + 1) + "-01";
        turnFrom(-1);
        reload();
    }
    function nextMonth() {
        if (++viewMonth > 11) { viewMonth = 0; viewYear++; }
        // The month today is in opens on today
        selectedDate = viewYear === now.getFullYear() && viewMonth === now.getMonth()
            ? todayIso : viewYear + "-" + pad(viewMonth + 1) + "-01";
        turnFrom(1);
        reload();
    }

    // One or two blocks: what is known from before, then the current state
    Process {
        id: agendaProc
        property string from: ""
        property string to: ""
        property real stamp: 0
        property var rows: []
        command: [Theme.scripts + "/gcal-agenda.py", from, to]
        stdout: SplitParser {
            onRead: line => {
                const f = line.split("\t");
                if (f[0] === "@begin") {
                    agendaProc.stamp = parseInt(f[1]);
                    agendaProc.rows = [];
                } else if (f[0] === "@end") {
                    cal.take(agendaProc);
                } else if (f.length >= 5) {
                    // date, time (empty = all day), day index, day count, title
                    const time = f[1].trim();
                    agendaProc.rows.push({
                        date: f[0], time: time, title: f.slice(4).join(" ").trim(), allDay: time === "",
                        dayIdx: parseInt(f[2]) || 1, dayCount: parseInt(f[3]) || 1
                    });
                }
            }
        }
        onExited: code => {
            // Another month was opened meanwhile
            if (from !== cal.firstDay) { Qt.callLater(cal.reload); return; }
            cal.failure = code;
            cal.loading = false;
        }
    }
    function take(p) {
        if (p.from !== firstDay) return;
        const days = {};
        for (const e of p.rows) days[e.date] = (days[e.date] || 0) + 1;
        events = p.rows;
        eventDays = days;
        since = p.stamp;
        knownFrom = p.from;
        knownTo = p.to;
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Left) cal.prevMonth();
            else if (ev.key === Qt.Key_Right) cal.nextMonth();
            else if (ev.key === Qt.Key_Home) cal.goToday();
            else return;
            ev.accepted = true;
        }

        RowLayout {
            id: calContent
            anchors { top: parent.top; left: parent.left; right: parent.right }
            anchors.margins: 22
            spacing: 40

            // ---- The month ----
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.minimumWidth: 416
                Layout.maximumWidth: 416
                spacing: 10

                // ---- Header: month bold on the left, bare arrows on the right ----
                RowLayout {
                    Layout.preferredHeight: 44
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 6
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    text: Qt.locale("en_US").monthName(cal.viewMonth) + " " + cal.viewYear
                        color: Theme.text
                        font { family: Theme.headFont; pixelSize: Theme.islandFontSize + (Theme.milk ? 2 : 6); bold: true }
                    }

                    // Back to today, once it is out of sight or not selected
                    GlyphButton {
                        readonly property bool away: !(cal.selectedDate === cal.todayIso)
                        text: "Today"
                        font.pixelSize: Theme.fontCaption
                        hitMargin: 4
                        enabled: away
                        opacity: away ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                        onClicked: cal.goToday()
                    }
                    GlyphButton { text: "󰅁"; font.pixelSize: Theme.islandFontSize + 6; hitMargin: 10; onClicked: cal.prevMonth() }
                    GlyphButton { text: "󰅂"; font.pixelSize: Theme.islandFontSize + 6; hitMargin: 10; onClicked: cal.nextMonth() }
                }

                // ---- Weekdays ----
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 0

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData.toUpperCase()
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.islandFontSize - 5; bold: true; letterSpacing: 1 }
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }

                // ---- Month grid: slides in from the side it was turned to ----
                Item {
                    Layout.fillWidth: true
                    implicitHeight: month.implicitHeight
                    opacity: 1 - Math.abs(cal.turn)
                    transform: Translate { x: cal.turn * 46 }

                    // Milk: the disc of the chosen day goes from day to day; today has its own
                    Glide {
                        at: month.chosen
                        shown: !!month.chosen && month.chosen.isSelected && !month.chosen.isToday
                        inset: (month.chosen?.height ?? 48) / 2 - 22
                        across: ((month.chosen?.width ?? 44) - 44) / 2
                        radius: 22
                        color: Theme.hoverBg
                    }
                    GridLayout {
                        id: month
                        property Item chosen: null
                        anchors { left: parent.left; right: parent.right }
                        columns: 7
                        columnSpacing: 0
                        rowSpacing: 2

                        Repeater {
                            // Only the weeks this month has
                            model: 7 * Math.ceil(((new Date(cal.viewYear, cal.viewMonth, 1).getDay() + 6) % 7
                                + new Date(cal.viewYear, cal.viewMonth + 1, 0).getDate()) / 7)

                            Item {
                                id: dayCell
                                onIsSelectedChanged: if (isSelected) month.chosen = dayCell
                                Component.onCompleted: if (isSelected) month.chosen = dayCell
                                required property int index
                                // Monday starts the week
                                readonly property int firstDow:
                                    (new Date(cal.viewYear, cal.viewMonth, 1).getDay() + 6) % 7
                                readonly property int dayNum: index - firstDow + 1
                                readonly property int daysInMonth:
                                    new Date(cal.viewYear, cal.viewMonth + 1, 0).getDate()
                                readonly property bool valid: dayNum >= 1 && dayNum <= daysInMonth
                                readonly property string iso:
                                    cal.viewYear + "-" + cal.pad(cal.viewMonth + 1) + "-" + cal.pad(dayNum)
                                readonly property bool isToday: {
                                    const t = new Date();
                                    return valid && t.getFullYear() === cal.viewYear
                                        && t.getMonth() === cal.viewMonth && t.getDate() === dayNum;
                                }
                                readonly property bool isSelected: valid && iso === cal.selectedDate

                                readonly property bool weekend: index % 7 > 4

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 48
                                scale: dcArea.pressed ? 0.88 : 1
                                Behavior on scale { Spring { kind: "press" } }

                                // Today is a filled disc, the selected day a tinted
                                // one that grows into place
                                Plate {
                                    id: dayDisc
                                    anchors.centerIn: parent
                                    width: 44
                                    height: 44
                                    radius: Theme.pill
                                    color: dayCell.isToday ? Theme.fill : Theme.hoverBg
                                    readonly property bool on: dayCell.isToday || dayCell.isSelected && !Theme.milk
                                    opacity: on ? 1 : 0
                                    scale: on ? 1 : 0.6
                                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    Behavior on scale { Spring { kind: "snappy" } }
                                    HoverGlow { watch: dayCell; active: dayCell.isToday; onAccent: true; reach: 60 }
                                }
                                Item {
                                    anchors.fill: dayDisc
                                    HoverField { active: dcArea.containsMouse && !dayCell.isToday; radius: Theme.pill; reach: 60 }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.valid ? parent.dayNum : ""
                                    color: parent.isToday ? (Theme.milk ? Theme.figure : Theme.accentFg)
                                        : parent.isSelected ? Theme.accent
                                        : parent.weekend ? Theme.textDim : Theme.text
                                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    font { family: Theme.font; pixelSize: Theme.liquid && parent.isToday ? 32 : Theme.fontBody; bold: parent.isToday || parent.isSelected }
                                }

                                // Dots for days with events: one per event (max 3)
                                Row {
                                    visible: dayCell.valid && cal.known && (cal.eventDays[dayCell.iso] || 0) > 0
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    spacing: 3

                                    Repeater {
                                        model: Math.min(cal.eventDays[dayCell.iso] || 0, 3)
                                        Rectangle {
                                            width: 4
                                            height: 4
                                            radius: 999
                                            color: dayCell.isToday ? Theme.accentFg : Theme.accent
                                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                }

                                // Not known yet whether there is something
                                Skeleton {
                                    visible: dayCell.valid && !cal.known && cal.loading
                                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                                    width: 4
                                    height: 4
                                    step: dayCell.index % 7
                                }

                                MouseArea {
                                    id: dcArea
                                    anchors.fill: parent
                                    enabled: parent.valid
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: cal.selectedDate = parent.iso
                                }
                            }
                        }
                    }
                }
            }

            // ---- The day ----
            ColumnLayout {
                id: daySide
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                spacing: 10

                // ---- Agenda of the selected day ----
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 6
                    Layout.preferredHeight: 44
                    spacing: 12
                    // Milk: the figure below says it, this only names it
                    Eyebrow {
                        visible: Theme.milk
                        Layout.fillWidth: true
                        accent: cal.selectedDate === cal.todayIso
                        text: cal.selectedDate === cal.todayIso ? "TODAY" : cal.fromToday(cal.selectedDate).toUpperCase()
                    }
                    Text {
                        visible: !Theme.milk
                        Layout.fillWidth: true
                        text: cal.selectedDate === cal.todayIso ? "Today" : cal.weekday(cal.selectedDate)
                        color: Theme.text
                        elide: Text.ElideRight
                        font { family: Theme.headFont; pixelSize: Theme.islandFontSize + 6; bold: true }
                    }
                    LoadChip {
                        id: state
                        loading: cal.loading
                        failed: cal.failure === 4 && cal.known   // else the card below says it
                        showAge: false
                        offline: cal.offline
                        since: cal.known ? cal.since : 0
                        onRetry: cal.reload()
                    }
                }
                Eyebrow {
                    visible: !Theme.milk
                    Layout.leftMargin: 4
                    Layout.bottomMargin: 4
                    text: cal.prettyDate(cal.selectedDate).toUpperCase()
                }

                // Milk: the day as a figure to look through, its name beside it
                // name level with its top, the rest on its line
                Item {
                    id: lockup
                    visible: Theme.milk
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Layout.bottomMargin: 14
                    implicitHeight: cap(day.font)
                    function cap(f) { return Math.round(f.pixelSize * 0.73); }
                    RollingText {
                        id: day
                        text: String(Number(cal.selectedDate.slice(8)))
                        color: Theme.figure
                        font { family: Theme.font; pixelSize: 124; weight: Font.ExtraBold; letterSpacing: -6 }
                        y: parent.height - dayLine.ascent
                        FontMetrics { id: dayLine; font: day.font }
                    }
                    // As one, its ink centred on that of the day
                    Item {
                        anchors { left: day.right; leftMargin: 18; right: parent.right; verticalCenter: parent.verticalCenter }
                        height: lockup.cap(dayName.font) + 14 + lockup.cap(dayNote.font)
                        Text {
                            id: dayName
                            width: parent.width
                            y: lockup.cap(font) - baselineOffset
                            text: cal.weekday(cal.selectedDate)
                            color: Theme.headline
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 38; weight: Font.ExtraBold }
                        }
                        Text {
                            id: dayNote
                            width: parent.width
                            y: parent.height - baselineOffset
                            text: cal.dayEvents.length === 0 ? cal.prettyDate(cal.selectedDate).replace(/^.*, (?=[A-Z])/, "")
                                : cal.dayEvents.length + (cal.dayEvents.length === 1 ? " event" : " events")
                            color: Theme.textDim
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                        }
                    }
                }

                // Glass: the day as a figure to look through. Another one melts into it
                RollingText {
                    visible: Theme.liquid
                    Layout.leftMargin: -4
                    Layout.topMargin: -34
                    Layout.bottomMargin: -22
                    text: String(Number(cal.selectedDate.slice(8))).padStart(2, "0")
                    color: cal.selectedDate === cal.todayIso ? Theme.accent : Theme.text
                    font { family: Theme.font; pixelSize: 190; bold: true }
                }

                // Nothing known: placeholders in the shape of the timed list
                Repeater {
                    model: !cal.known && cal.loading ? [190, 260, 150] : []
                    RowLayout {
                        id: ghost
                        required property int modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.preferredHeight: 26
                        spacing: 24
                        Skeleton { implicitWidth: 56; step: ghost.index }
                        Skeleton { implicitWidth: ghost.modelData; step: ghost.index + 1 }
                        Item { Layout.fillWidth: true }
                    }
                }

                // Failed, with nothing (or only old data) to show
                LoadError {
                    visible: cal.failure !== 0 && (!cal.known && !cal.loading || cal.failure === 3 || cal.failure === 5)
                    Layout.fillWidth: true
                    icon: cal.failure === 3 || cal.failure === 5 ? "󰊭" : cal.offline ? "󰤮" : "󰀦"
                    title: cal.failure === 3 ? "No Google account connected"
                        : cal.failure === 5 ? "Google wants you to sign in again"
                        : cal.offline ? "No internet connection" : "Google Calendar is not reachable"
                    detail: cal.failure === 3 || cal.failure === 5 ? "GNOME Settings → Online Accounts → Google"
                        : "Your events could not be loaded, this month may well have some."
                    onRetry: cal.reload()
                }

                Text {
                    visible: cal.known && cal.dayEvents.length === 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    // Only a current answer is a plain "no"
                    text: cal.loading ? "No events so far, still checking…"
                        : cal.failure !== 0 ? "No events when it was last checked"
                        : "No events on this day"
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 1 }
                }

                Text {
                    visible: state.failed && !cal.loading
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: "Last updated " + state.stamp + ", newer events are missing"
                    color: state.warn
                    wrapMode: Text.WordWrap
                    font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
                }

                // ---- All-day events: accent chips that wrap, the way Apple's
                // day view banners them above the timeline ----
                Flow {
                    visible: cal.allDayEvents.length > 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.topMargin: 2
                    spacing: 6

                    Repeater {
                        model: cal.allDayEvents

                        Plate {
                            id: chip
                            required property var modelData
                            readonly property bool multiDay: modelData.dayCount > 1
                            // Long titles take the full row and elide instead of overflowing
                            readonly property int maxWidth: parent.width
                            implicitWidth: Math.min(maxWidth, chipRow.implicitWidth + 26)
                            implicitHeight: 36
                            radius: Theme.pill
                            color: Theme.hoverBg
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                            Row {
                                id: chipRow
                                anchors.left: parent.left
                                anchors.leftMargin: 13
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8

                                Rectangle {
                                    width: 7
                                    height: 7
                                    radius: 999
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Theme.accent
                                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chip.modelData.title
                                    color: Theme.accent
                                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                                    elide: Text.ElideRight
                                    // Leave room for dot, gaps, the day counter and the chip padding
                                    width: Math.min(implicitWidth,
                                        chip.maxWidth - 26 - 7 - 8 - (chip.multiDay ? chipSpan.implicitWidth + 8 : 0))
                                }

                                Text {
                                    id: chipSpan
                                    visible: chip.multiDay
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Day " + chip.modelData.dayIdx + " of " + chip.modelData.dayCount
                                    color: Theme.textDim
                                    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                    font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true; letterSpacing: 0.5 }
                                }
                            }
                        }
                    }
                }

                // ---- Timed events: time, a rail in the accent, the title. Today
                // the next one says how long there is until then ----
                ColumnLayout {
                    visible: cal.timedEvents.length > 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.topMargin: cal.allDayEvents.length > 0 ? 8 : 0
                    spacing: 12

                    Repeater {
                        model: cal.timedEvents

                        RowLayout {
                            id: ev
                            required property var modelData
                            readonly property bool next: cal.nextTime !== "" && modelData.time === cal.nextTime
                            Layout.fillWidth: true
                            spacing: 14

                            Text {
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredWidth: 62
                                text: ev.modelData.time
                                color: ev.next ? Theme.accent : Theme.textDim
                                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                            }
                            Rectangle {
                                Layout.fillHeight: true
                                implicitWidth: 4
                                radius: 2
                                color: Theme.accent
                                opacity: ev.next ? 1 : 0.45
                                Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: ev.modelData.title
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
                                    elide: Text.ElideRight
                                    maximumLineCount: 2
                                    wrapMode: Text.WordWrap
                                }
                                Text {
                                    visible: ev.next
                                    text: cal.nextIn
                                    color: Theme.accent
                                    font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: true }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
