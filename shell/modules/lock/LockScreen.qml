// =============================================================================
// One screen of the lock: the wallpaper, and in the middle one group - the
// date as an eyebrow, a thin oversized clock, the password pill below it.
//
// Motion (calm ease-outs, nothing overshoots):
//   lock       crossfades in over the desktop (session_lock_xray keeps it
//              drawn underneath); the wallpaper settles from a slight zoom
//              and the group rises a few pixels into place
//   pill up    on any key or mouse move: the pill eases in, the clock
//              glides up to make room, the wallpaper frosts (blur, a
//              little darker) like macOS
//   minute     the changed digits roll (RollingDigit)
//   unlock     everything fades while the wallpaper zooms toward you
//
// Glass: clock, date and dots are cut from it. hyprglass does not reach a lock
// surface, so they do it themselves (../../liquid/Cut.qml).
//
// Under everything sits an opaque floor: once the lock is in, nothing of
// the desktop shows through, even without a wallpaper.
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import Quickshell
import "../../theme"
import "../../liquid"

Item {
    id: scr

    required property var lockState
    readonly property var st: lockState

    // 0 -> 1 as the lock comes in, back to 0 on the way out
    property real shown: st.shown ? 1 : 0
    Behavior on shown {
        NumberAnimation { duration: scr.st.phase === "unlocking" ? 320 : 420; easing.type: Easing.OutCubic }
    }
    // The pill is up: the clock glides up to make room (no overshoot -
    // the lock screen moves calmly)
    property real up: st.revealed ? 1 : 0
    Behavior on up { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    // ...and the wallpaper frosts behind it
    property real frost: st.revealed ? 1 : 0
    Behavior on frost { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    opacity: shown

    Component.onCompleted: {
        st.shown = true;
        input.forceActiveFocus();
    }

    // ---- Floor and wallpaper ----
    Rectangle {
        anchors.fill: parent
        color: Theme.base
    }

    // The wallpaper itself stays hidden: the screen shows it through
    // wallFx, the password pill samples it for its own material
    Image {
        id: wall
        anchors.fill: parent
        visible: false
        source: scr.st.wallpaper !== "" ? "file://" + scr.st.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.round(width * Screen.devicePixelRatio)
        sourceSize.height: Math.round(height * Screen.devicePixelRatio)
    }
    MultiEffect {
        id: wallFx
        anchors.fill: parent
        source: wall
        autoPaddingEnabled: false
        opacity: wall.status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        scale: 1 + 0.05 * (1 - scr.shown)
        blurEnabled: true
        blurMax: 64
        blur: (scr.glass ? 1 : 0.6) * scr.frost
        brightness: (scr.glass ? 0 : -0.12) * scr.frost
        saturation: (scr.glass ? 0 : 0.1) * scr.frost
    }

    readonly property bool glass: Theme.surfaceMode === "glass"
    // What the glass sees: the wallpaper as it is shown
    ShaderEffectSource {
        id: deskView
        width: 1; height: 1
        visible: false
        sourceItem: scr.glass ? wallFx : null
        sourceRect: Qt.rect(0, 0, scr.width, scr.height)
        textureSize: Qt.size(Math.round(scr.width / 2), Math.round(scr.height / 2))
        smooth: true
        mipmap: true
    }

    // ---- Geometry, from the font's ink (not its line box) ----
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string timeText: Qt.formatDateTime(clock.date, "HH:mm")

    readonly property font clockFont: Qt.font({ family: Theme.font, pixelSize: glass ? figure : 150, weight: glass ? Font.Bold : Font.Light, letterSpacing: glass ? -0.05 * figure : -6 })
    readonly property font dateFont: Qt.font({ family: Theme.font, pixelSize: glass ? Math.max(1, 0.13 * figure) : 15, bold: true, letterSpacing: glass ? 0 : 3 })
    // Glass: the clock is the picture's lens, as large as the screen can take
    readonly property int figure: Math.max(1, Math.round(Math.min(height * 0.36, width * 0.22)))
    FontMetrics { id: clockFm; font: scr.clockFont }
    FontMetrics { id: dateFm; font: scr.dateFont }
    // Ink heights above the baseline: digits, and the date's capitals
    // (`height`: a call alone would not notice another font)
    readonly property real digitInk: clockFm.height && -clockFm.tightBoundingRect("0123456789").y
    readonly property real capInk: dateFm.height && -dateFm.tightBoundingRect("ABCDEFGHIJKLMNOPQRSTUVWXYZ").y

    // The stack, top to bottom: date, 44 px, digits, 56 px, pill. Centered
    // a little above the middle (the optical center) - without the pill
    // while it is hidden, with it while it is up
    readonly property real gapDate: glass ? 0.18 * figure : 44
    readonly property real gapPill: glass ? 0.17 * figure : 56
    readonly property real optical: 30
    readonly property real stackIdle: capInk + gapDate + digitInk
    readonly property real stackUp: stackIdle + gapPill + pill.implicitHeight
    function baselineFor(stack) { return height / 2 - optical - stack / 2 + capInk + gapDate + digitInk; }
    // Digits' baseline: between the two layouts by `up`, and a few pixels
    // low while the lock is still fading in
    readonly property real digitBaseline: baselineFor(stackIdle) + (baselineFor(stackUp) - baselineFor(stackIdle)) * up
                                     + 24 * (1 - shown)

    // ---- Date and clock (soft shadows in the base color for legibility
    // on bright wallpapers) ----
    Text {
        id: date
        anchors.horizontalCenter: parent.horizontalCenter
        y: scr.digitBaseline - scr.digitInk - scr.gapDate - dateFm.ascent - padding
        padding: scr.glass ? 44 : 0         // for the shadow
        text: scr.glass ? Qt.formatDateTime(clock.date, "dddd d MMMM") : Qt.formatDateTime(clock.date, "dddd · d. MMMM").toUpperCase()
        font: scr.dateFont
        color: scr.glass ? Theme.clear : Theme.accent
        layer.enabled: !scr.glass
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.base
            shadowBlur: 0.8
            shadowOpacity: 0.85
            blurMax: 24
        }
    }
    Loader {
        active: scr.glass
        sourceComponent: Cut { of: date; desk: deskView; field: scr; tone: Theme.clear; dark: Theme.lightBase; body: 9 }
    }

    Item {
        id: digits
        readonly property real room: 0.2 * scr.figure      // for the shadow
        width: figures.width + 2 * room
        height: figures.height
        // (the last figure reaches beyond its slot, by the spacing)
        x: (scr.width - width) / 2 + (scr.glass ? scr.clockFont.letterSpacing : 0)
        y: scr.digitBaseline - clockFm.ascent
        Row {
            id: figures
            x: digits.room
            Repeater {
                model: 5   // "HH:mm"
                RollingDigit {
                    required property int index
                    text: scr.timeText.charAt(index)
                    font: scr.clockFont
                    color: Theme.text
                }
            }
        }
        layer.enabled: !scr.glass
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.base
            shadowBlur: 1.0
            shadowOpacity: 0.6
            blurMax: 48
        }
    }
    Loader {
        active: scr.glass
        sourceComponent: Cut { of: digits; desk: deskView; field: scr; tone: Theme.clear; dark: Theme.lightBase; body: 0.078 * scr.figure }
    }

    // ---- Pointer: any movement brings the pill up ----
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: scr.st.revealed ? Qt.ArrowCursor : Qt.BlankCursor
        property point last: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            if (last.x >= 0 && Math.abs(mouse.x - last.x) + Math.abs(mouse.y - last.y) > 4) scr.st.reveal();
            last = Qt.point(mouse.x, mouse.y);
        }
        onPressed: {
            scr.st.reveal();
            input.forceActiveFocus();
        }
    }

    // Where the login screen puts its words
    readonly property real pillBottom: pill.y + pill.height

    PasswordPill {
        id: pill
        lockState: scr.st
        backdrop: wall
        desk: deskView
        field: scr
        anchors.horizontalCenter: parent.horizontalCenter
        y: scr.digitBaseline + scr.gapPill
    }

    // ---- Keyboard: an invisible field takes the typing (compose keys and
    // all), the pill draws it ----
    TextInput {
        id: input
        width: 0
        height: 0
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: scr.st.phase !== "idle"
        onTextChanged: if (text !== scr.st.password) scr.st.password = text
        Keys.onPressed: event => {
            scr.st.reveal();
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                scr.st.submit();
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape) {
                scr.st.clear();
                scr.st.revealed = false;
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }
        Connections {
            target: scr.st
            function onPasswordChanged() {
                if (input.text !== scr.st.password) input.text = scr.st.password;
            }
        }
    }
}
