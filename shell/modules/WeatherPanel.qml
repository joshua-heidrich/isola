// =============================================================================
// Weather island (Dynamic Island from the weather segment in the bar center).
// Current readings, the next hours as a temperature curve (HourCurve) and a
// 7-day outlook from Open-Meteo; location,
// icon map and descriptions come from SystemState (shared with the bar pill).
// Until the first answer the island is a skeleton of itself; without a
// connection it says so and how old the shown readings are.
// Escape closes (IslandPanel).
// =============================================================================
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../scenes"
import "../services"

IslandPanel {
    id: weather
    sign: "weather"
    scene: Component { WeatherScene { panel: weather } }

    panelWidth: Theme.islandWide
    cascade: weatherContent
    // Height follows the content (current block + hourly strip + 7-day list)
    panelHeight: Math.min(1300, weatherContent.implicitHeight + 44)
    focusTarget: content

    onAboutToOpen: reload()

    // Current readings
    property var current: null   // { temp, feels, humidity, wind, code, precip,
                                 //   sunrise, sunset, uv }
    property var hours: []       // [{ label, icon, temp, rain }] - next hours
    property var days: []        // [{ label, icon, desc, min, max, rain }]
    property bool loading: false
    property bool failed: false
    property real since: 0       // epoch of the readings, 0 = none yet
    readonly property bool offline: SystemState.netKind === "none"

    // Week-wide extremes scale the 7-day range bars
    readonly property real weekMin: days.length > 0
        ? days.reduce((m, d) => Math.min(m, d.min), 99) : 0
    readonly property real weekMax: days.length > 0
        ? days.reduce((m, d) => Math.max(m, d.max), -99) : 1

    // Colors of a temperature: ice blue over green to red, like Apple's bars
    readonly property var tempStops: (Theme.lightBase
        ? [[-10, "#4a63d8"], [0, "#2f8fd6"], [10, "#1f9f86"], [18, "#6f9a1c"], [25, "#d19a00"], [32, "#d9651f"], [38, "#c8281e"]]
        : [[-10, "#8ea2ff"], [0, "#7cc7ff"], [10, "#6fdcc0"], [18, "#b8e06a"], [25, "#f7d154"], [32, "#ff9f4a"], [38, "#ff5d52"]])
        .map(([t, c]) => [t, Qt.color(c)])
    function tempColor(t) {
        const s = tempStops, v = Math.max(s[0][0], Math.min(s[s.length - 1][0], t));
        const i = Math.max(1, s.findIndex(p => v <= p[0]));
        const [a, ca] = s[i - 1], [b, cb] = s[i], f = (v - a) / (b - a);
        const c = Qt.rgba(ca.r + (cb.r - ca.r) * f, ca.g + (cb.g - ca.g) * f, ca.b + (cb.b - ca.b) * f, 1);
        return Theme.milk ? Theme.glass(c) : c;
    }

    function reload() {
        loading = true;
        fetchProc.running = true;
    }
    Timer {
        interval: 15000
        running: weather.shown && weather.failed && !weather.loading
        repeat: true
        onTriggered: weather.reload()
    }
    Connections {
        target: SystemState
        function onNetKindChanged() { if (weather.shown && weather.failed && !weather.offline) weather.reload(); }
    }

    Process {
        id: fetchProc
        command: ["curl", "-sf", "--max-time", "6",
            "https://api.open-meteo.com/v1/forecast?" + SystemState.weatherLocation
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,precipitation"
            + "&hourly=temperature_2m,weather_code,precipitation_probability&forecast_hours=12"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max"
            + "&timezone=auto&forecast_days=7"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    weather.current = {
                        temp: Math.round(d.current.temperature_2m),
                        feels: Math.round(d.current.apparent_temperature),
                        humidity: d.current.relative_humidity_2m,
                        wind: Math.round(d.current.wind_speed_10m),
                        code: d.current.weather_code,
                        precip: d.current.precipitation,
                        sunrise: (d.daily.sunrise[0] ?? "").substring(11, 16),
                        sunset: (d.daily.sunset[0] ?? "").substring(11, 16),
                        uv: Math.round(d.daily.uv_index_max[0] ?? 0)
                    };
                    const hrs = [];
                    for (let i = 0; i < d.hourly.time.length; i++) {
                        hrs.push({
                            label: i === 0 ? "Now" : d.hourly.time[i].substring(11, 13),
                            icon: SystemState.weatherIcon(d.hourly.weather_code[i]),
                            temp: Math.round(d.hourly.temperature_2m[i]),
                            rain: d.hourly.precipitation_probability[i] ?? 0
                        });
                    }
                    weather.hours = hrs;
                    const out = [];
                    const names = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"];
                    for (let i = 0; i < d.daily.time.length; i++) {
                        const dt = new Date(d.daily.time[i] + "T12:00:00");
                        out.push({
                            label: i === 0 ? "Today"
                                : names[dt.getDay()] + " " + String(dt.getDate()).padStart(2, "0") + ".",
                            icon: SystemState.weatherIcon(d.daily.weather_code[i]),
                            desc: SystemState.weatherDescribe(d.daily.weather_code[i]),
                            min: Math.round(d.daily.temperature_2m_min[i]),
                            max: Math.round(d.daily.temperature_2m_max[i]),
                            rain: d.daily.precipitation_probability_max[i] ?? 0
                        });
                    }
                    weather.days = out;
                    weather.since = Date.now() / 1000;
                    weather.failed = false;
                } catch (e) {
                    weather.failed = true;
                }
                weather.loading = false;
            }
        }
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true

        ColumnLayout {
            id: weatherContent
            anchors { top: parent.top; left: parent.left; right: parent.right }
            anchors.margins: 22
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: 6
                Eyebrow { Layout.fillWidth: true; text: SystemState.weatherCity.toUpperCase() }
                LoadChip {
                    loading: weather.loading
                    failed: weather.failed && weather.current !== null
                    offline: weather.offline
                    since: weather.since
                    onRetry: weather.reload()
                }
            }

            // ---- Nothing known yet: the shape of what is coming ----
            ColumnLayout {
                visible: weather.current === null && weather.loading
                Layout.fillWidth: true
                spacing: 18
                RowLayout {
                    spacing: 18
                    Skeleton { implicitWidth: 74; implicitHeight: 74; radius: 37 }
                    ColumnLayout {
                        spacing: 12
                        Skeleton { implicitWidth: 130; implicitHeight: 40; step: 1 }
                        Skeleton { implicitWidth: 230; step: 1 }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Repeater {
                        model: 12
                        Item {
                            id: hourGhost
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: 84
                            Skeleton { anchors.horizontalCenter: parent.horizontalCenter; width: 32; height: 84; step: Math.floor(hourGhost.index / 2) }
                        }
                    }
                }
                Repeater {
                    model: 7
                    RowLayout {
                        id: dayGhost
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        spacing: 24
                        Skeleton { implicitWidth: 70; step: Math.floor(dayGhost.index / 2) }
                        Skeleton { implicitWidth: 26; step: Math.floor(dayGhost.index / 2) }
                        Skeleton { Layout.fillWidth: true; implicitHeight: 8; step: 1 + Math.floor(dayGhost.index / 2) }
                    }
                }
            }
            LoadError {
                visible: weather.current === null && weather.failed && !weather.loading
                Layout.fillWidth: true
                icon: weather.offline ? "󰤮" : "󰀦"
                title: weather.offline ? "No internet connection" : "The weather service is not reachable"
                detail: "There is no forecast to show yet."
                onRetry: weather.reload()
            }

            // ---- Now: the big reading, and the details beside it ----
            RowLayout {
                visible: weather.current !== null
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                spacing: 20

                // Milk: sky, figure and words as one, on the middle of the figure
                InkText {
                    visible: Theme.milk
                    Layout.leftMargin: 2
                    text: weather.current ? SystemState.weatherIcon(weather.current.code) : ""
                    color: Theme.accent
                    font { family: Theme.headFont; pixelSize: 112 }
                }
                InkText {
                    visible: Theme.milk
                    Layout.leftMargin: 10
                    Layout.topMargin: 8; Layout.bottomMargin: 8
                    text: weather.current ? weather.current.temp + "°" : ""
                    color: Theme.figure
                    font { family: Theme.headFont; pixelSize: 128; weight: Font.ExtraBold; letterSpacing: -6 }
                }
                ColumnLayout {
                    visible: Theme.milk
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: weather.current ? SystemState.weatherDescribe(weather.current.code) : ""
                        color: Theme.headline
                        elide: Text.ElideRight
                        font { family: Theme.headFont; pixelSize: 32; bold: true }
                    }
                    Text {
                        text: weather.current ? "feels like " + weather.current.feels + "°" : ""
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
                    }
                }
                Text {
                    visible: !Theme.milk
                    text: weather.current ? SystemState.weatherIcon(weather.current.code) : ""
                    color: Theme.accent
                    font { family: Theme.headFont; pixelSize: Theme.liquid ? 130 : 84 }
                }
                ColumnLayout {
                    visible: !Theme.milk
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.topMargin: Theme.liquid ? -26 : 0
                        Layout.bottomMargin: Theme.liquid ? -14 : 0
                        text: weather.current ? weather.current.temp + "°" : ""
                        color: Theme.text
                        font { family: Theme.headFont; pixelSize: Theme.liquid ? 150 : 64; bold: true }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: weather.current ? SystemState.weatherDescribe(weather.current.code)
                            + "  ·  feels like " + weather.current.feels + "°" : ""
                        color: Theme.textDim
                        elide: Text.ElideRight
                        font { family: Theme.font; pixelSize: Theme.islandFontSize - 2 }
                    }
                }
                GridLayout {
                    columns: 3
                    columnSpacing: 30
                    rowSpacing: 14
                    Repeater {
                        model: weather.current ? [
                            ["󰖎", "Humidity", weather.current.humidity + "%"],
                            ["󰖝", "Wind", weather.current.wind + " km/h"],
                            ["󰖗", "Rain", weather.current.precip + " mm"],
                            ["󰖜", "Sunrise", weather.current.sunrise],
                            ["󰖛", "Sunset", weather.current.sunset],
                            ["󰖨", "UV index", weather.current.uv]
                        ] : []
                        ColumnLayout {
                            id: detail
                            required property var modelData
                            spacing: 1
                            Text {
                                text: detail.modelData[0] + " " + detail.modelData[1]
                                color: Theme.textDim
                                font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow }
                            }
                            Text {
                                text: detail.modelData[2]
                                color: Theme.text
                                font { family: Theme.font; pixelSize: Theme.islandFontSize - 2; bold: true }
                            }
                        }
                    }
                }
            }

            // ---- The next hours as a curve ----
            HourCurve {
                visible: weather.hours.length > 0
                Layout.fillWidth: true
                hours: weather.hours
                live: weather.expanded
            }

            // ---- 7-day outlook (Column instead of ListView: height follows content) ----
            ColumnLayout {
                visible: weather.days.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 11

                Repeater {
                    model: weather.days

                    RowLayout {
                        id: day
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 14

                        Text {
                            Layout.preferredWidth: 90
                            text: modelData.label
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: modelData.label === "Today" }
                        }
                        Text {
                            Layout.preferredWidth: 36
                            text: modelData.icon
                            color: Theme.accent
                            font { family: Theme.font; pixelSize: Theme.islandFontSize + 6 }
                        }
                        Text {
                            Layout.preferredWidth: 56
                            text: modelData.rain > 0 ? "󰖌 " + modelData.rain + "%" : ""
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.islandFontSize - 3 }
                        }
                        Text {
                            Layout.preferredWidth: 38
                            text: modelData.min + "°"
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.fontBody }
                            horizontalAlignment: Text.AlignRight
                        }
                        // Temperature range mapped onto the week's extremes,
                        // colored by how warm it is; the dot is the reading
                        // of right now. The bars grow when the island opens
                        Item {
                            id: span
                            Layout.fillWidth: true
                            implicitHeight: 7
                            readonly property real range: Math.max(1, weather.weekMax - weather.weekMin)
                            function at(t) { return Math.max(0, Math.min(1, (t - weather.weekMin) / range)) * width; }

                            // (milk: the track stops short of the bar, letters do not lie on letters)
                            Rectangle {
                                visible: Theme.milk && width > 4
                                x: bar.x + bar.width + 5
                                width: parent.width - x; height: parent.height; radius: 999
                                color: Theme.trace(Theme.textDim, 0.10)
                            }
                            Rectangle {
                                visible: width > 4
                                width: Theme.milk ? bar.x - 5 : parent.width
                                anchors.verticalCenter: parent.verticalCenter
                                height: Theme.liquid ? 2 : parent.height
                                radius: 999
                                color: Theme.trace(Theme.textDim, Theme.milk ? 0.10 : 0.16)
                            }
                            Rectangle {
                                id: bar
                                x: span.at(modelData.min)
                                width: weather.expanded ? Math.max(12, span.at(modelData.max) - x) : 12
                                height: parent.height
                                radius: 999
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: weather.tempColor(modelData.min) }
                                    GradientStop { position: 0.5; color: weather.tempColor((modelData.min + modelData.max) / 2) }
                                    GradientStop { position: 1; color: weather.tempColor(modelData.max) }
                                }
                                Behavior on width { NumberAnimation { duration: weather.expanded ? 420 + 45 * day.index : 0; easing.type: Easing.OutCubic } }
                            }
                            Rectangle {
                                visible: day.index === 0 && weather.current !== null
                                x: Math.max(0, Math.min(span.width - width, span.at(weather.current?.temp ?? 0) - width / 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 13
                                height: 13
                                radius: 999
                                color: Theme.text
                                border.width: Theme.clearType ? 0 : 3
                                border.color: Theme.themeBg
                            }
                        }
                        Text {
                            Layout.preferredWidth: 38
                            text: modelData.max + "°"
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontBody; bold: true }
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
        }
    }
}
