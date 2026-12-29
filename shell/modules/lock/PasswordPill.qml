// =============================================================================
// The lock screen's password pill, as minimal as it gets: a capsule in the
// shell's surface look, no border, no text, no caret, no button - only the
// dots.
//   material   the same as the bar's pills (Theme.paneBg): light or dark base;
//              blur = frosted and vibrant, glass = a clear magnifying lens
//              with a lit edge, solid / flat = opaque. hyprglass, which
//              draws that material on the desktop, does not reach a lock
//              surface, so the pill draws it from the wallpaper itself
//   typing     each dot fades and grows in, backspace fades it out again;
//              the row re-centers in one glide instead of jumping
//   checking   a soft wave runs across the dots while PAM verifies
//   wrong      the capsule shakes like macOS, flushes red, the dots fade
//   unlocking  the dots turn accent as everything fades away
// Enter submits. Caps Lock shows as a small glyph at the left end.
// =============================================================================
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import "../../theme"

Item {
    id: pill

    required property var lockState
    readonly property var st: lockState
    // What lies behind the pill (the unblurred wallpaper, filling the
    // pill's parent): the source of the glass and blur materials
    property Item backdrop: null
    property color base: Theme.paneBg      // the polkit prompt sits on a sheet and lifts it

    implicitWidth: 320
    implicitHeight: 52

    // ---- Reveal: eases in under the clock, steps back when idle ----
    property real reveal: st.revealed ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    opacity: reveal
    scale: 0.96 + 0.04 * reveal

    // ---- Wrong password: shake and a red flush ----
    property real shakeX: 0
    property real flush: 0
    transform: Translate { x: pill.shakeX }
    Connections {
        target: pill.st
        function onFailuresChanged() { shake.restart(); flushAnim.restart(); }
    }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: pill; property: "shakeX"; to: -14; duration: 60; easing.type: Easing.OutSine }
        NumberAnimation { target: pill; property: "shakeX"; to: 11; duration: 90; easing.type: Easing.InOutSine }
        NumberAnimation { target: pill; property: "shakeX"; to: -7; duration: 85; easing.type: Easing.InOutSine }
        NumberAnimation { target: pill; property: "shakeX"; to: 4; duration: 80; easing.type: Easing.InOutSine }
        NumberAnimation { target: pill; property: "shakeX"; to: -2; duration: 75; easing.type: Easing.InOutSine }
        NumberAnimation { target: pill; property: "shakeX"; to: 0; duration: 70; easing.type: Easing.OutSine }
    }
    SequentialAnimation {
        id: flushAnim
        NumberAnimation { target: pill; property: "flush"; to: 1; duration: 120; easing.type: Easing.OutCubic }
        NumberAnimation { target: pill; property: "flush"; to: 0; duration: 700; easing.type: Easing.OutCubic }
    }

    // ---- Checking: one wave running across the dots ----
    property real wave: 0
    NumberAnimation on wave {
        running: pill.st.phase === "checking"
        from: 0; to: 1
        duration: 1000
        loops: Animation.Infinite
    }

    // ---- Material ----
    readonly property bool glass: Theme.surfaceMode === "glass"
    readonly property bool material: Theme.translucent && backdrop !== null

    Rectangle {
        id: capsuleMask
        anchors.fill: parent
        radius: height / 2
        visible: false
        layer.enabled: true
    }

    // What is behind, cut to the capsule: frosted for blur, a clear dome
    // that magnifies for glass
    Item {
        anchors.fill: parent
        visible: pill.material
        layer.enabled: visible
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: capsuleMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        ShaderEffectSource {
            id: behind
            // A margin around the pill, so the blur has real content
            // past the edges instead of smearing them
            readonly property real m: 48
            visible: false
            sourceItem: pill.material ? pill.backdrop : null
            // The backdrop stays put while the pill shakes
            sourceRect: Qt.rect(pill.x + pill.shakeX - m, pill.y - m, pill.width + 2 * m, pill.height + 2 * m)
            textureSize: Qt.size(Math.ceil(sourceRect.width * Screen.devicePixelRatio),
                                 Math.ceil(sourceRect.height * Screen.devicePixelRatio))
        }
        MultiEffect {
            x: -behind.m
            y: -behind.m
            width: pill.width + 2 * behind.m
            height: pill.height + 2 * behind.m
            source: behind
            autoPaddingEnabled: false
            scale: pill.glass ? 1.12 : 1
            blurEnabled: true
            blurMax: 64
            blur: pill.glass ? 0.06 : 1.0
            saturation: pill.glass ? 0.25 : 0.4
        }
    }

    // The surface veil (opaque for solid / flat), flushing red on a wrong
    // password
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.tint(pill.base, Qt.rgba(Theme.danger.r, Theme.danger.g, Theme.danger.b, 0.5 * pill.flush))
        Behavior on color { enabled: pill.flush === 0; ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
    }

    // Glass only: a lit edge, light from above, a soft shadow below - what
    // reads as a slab of glass (the desktop glass look's bevel)
    Item {
        anchors.fill: parent
        visible: pill.material && pill.glass
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.55) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.06) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.22) }
            }
            layer.enabled: parent.visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: rimMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }
        Rectangle {
            id: rimMask
            anchors.fill: parent
            radius: height / 2
            color: "transparent"
            border.width: 1.5
            border.color: "white"
            visible: false
            layer.enabled: true
        }
    }

    // ---- Caps Lock ----
    Text {
        anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
        text: String.fromCodePoint(0xF0632)
        color: Theme.textDim
        font { family: Theme.font; pixelSize: 20 }
        opacity: pill.st.capsLock ? 0.9 : 0
        scale: pill.st.capsLock ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    }

    // ---- Dots: ten fixed slots. The visible count glides, so the row
    // re-centers smoothly as dots come and go; each dot fades and grows in
    // on its own, and fades out instead of vanishing ----
    readonly property int dotCount: Math.min(st.password.length, 10)
    property real glideCount: dotCount
    Behavior on glideCount { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    readonly property real step: 22

    Repeater {
        model: 10
        Rectangle {
            id: dot
            required property int index
            readonly property bool lit: index < pill.dotCount
            property real presence: lit ? 1 : 0
            Behavior on presence { NumberAnimation { duration: dot.lit ? 240 : 200; easing.type: Easing.OutCubic } }

            width: 10
            height: 10
            radius: 5
            x: (pill.width - width) / 2 + (index - (pill.glideCount - 1) / 2) * pill.step
            y: (pill.height - height) / 2
            scale: 0.4 + 0.6 * presence
            color: pill.st.phase === "unlocking" ? Theme.accent : Theme.text
            Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
            // While checking, a brightness wave runs left to right
            opacity: presence * (pill.st.phase !== "checking" ? 1
                : 0.4 + 0.6 * (0.5 + 0.5 * Math.cos(2 * Math.PI * (pill.wave - index / Math.max(pill.dotCount, 1)))))
        }
    }
}
