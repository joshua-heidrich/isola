// Appearance preview: a drawn miniature showing what the choice actually
// looks like.
//   dark/light   the scheme as a moon or sun
//   crt          a little CRT whose tube lights up while the filter is on
//   tinted/pure  contrast of the opaque surfaces as a split disc: themed
//                colors, or pure black and white
//   pills        a piece of the bar: capsules with signs; scenes a large
//                figure without any. The other looks draw themselves (`look`)
//   glass/blur/solid/flat  a mini window over a wallpaper blob: clear glass
//                shows the blob sharp behind a lit rim, blur shows it
//                frosted, solid cuts it off inside an accent frame, flat
//                cuts it off without one
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../../theme"
import ".."

Item {
    id: lt

    property string kind: "dark"
    property QtObject look: null         // a look of the shell (services/Looks.qml)
    property string label: ""
    property bool on: false
    property bool dimmed: false
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredWidth: 1   // equal share regardless of preview size
    implicitHeight: 104
    opacity: dimmed ? 0.4 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    scale: ltArea.pressed && !dimmed ? 0.93 : 1
    Behavior on scale { Spring { kind: "press" } }

    // Selection is unmistakable: accent-tinted backdrop with a ring,
    // the others sit on a quiet one
    Rectangle {
        anchors.fill: parent
        radius: Theme.corner(18)
        color: lt.on && !Theme.liquid ? Theme.hoverBg : Theme.card
        border.width: lt.on && !Theme.liquid ? 2 : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Behavior on border.width { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        HoverCard { watch: lt; active: !lt.dimmed; reach: 130 }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 7

        Item {
            id: pv
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 88
            implicitHeight: 56
            readonly property bool surface: ["glass", "blur", "solid", "flat"].includes(lt.kind)
            readonly property bool wall: surface && !Theme.liquid
            readonly property bool disc: lt.kind === "tinted" || lt.kind === "pure"
            // Window chrome and text lines of the miniature (light ink on
            // the dark mini-window, independent of the scheme)
            readonly property color ink: inkA(0.63)
            function inkA(a) { return Qt.rgba(1, 1, 1, a); }
            // Wallpaper gradient ends, and the color at a point across it
            readonly property color wallA: Qt.darker(Theme.solidAccent, 1.9)
            readonly property color wallB: Qt.lighter(Theme.solidAccent, 1.15)
            function wallAt(t) {
                return Qt.rgba(wallA.r + (wallB.r - wallA.r) * t, wallA.g + (wallB.g - wallA.g) * t,
                    wallA.b + (wallB.b - wallA.b) * t, 1);
            }

            // Bar: a stretch of it, the tiles being the real ones
            Row {
                visible: lt.kind === "pills"
                anchors.centerIn: parent
                spacing: 7
                Repeater {
                    model: [["󰃭", "29"], ["󰒃", "97"]]
                    Rectangle {
                        required property var modelData
                        width: 68; height: 34; radius: 17
                        color: Theme.liquid ? "transparent" : Theme.surface
                        Text {
                            anchors.centerIn: parent
                            text: modelData[0] + " " + modelData[1]
                            color: lt.on ? Theme.accent : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            font { family: Theme.font; pixelSize: 16; bold: true }
                        }
                    }
                }
            }
            // Scenes: no capsule, one large figure on the open desk
            Text {
                visible: lt.kind === "scenes"
                anchors.centerIn: parent
                text: "29"
                color: lt.on ? Theme.accent : Theme.textDim
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.font; pixelSize: 54; weight: Font.ExtraBold; letterSpacing: -4 }
            }
            // In glass a surface is a drop of its material: clear, frozen,
            // opaque in a ring, opaque
            Rectangle {
                visible: pv.surface && Theme.liquid
                anchors.centerIn: parent
                width: 50; height: 50; radius: 25
                color: lt.kind === "glass" ? Theme.accent : lt.kind === "blur" ? Theme.ice(Theme.solidAccent)
                    : Theme.solidAccent
                scale: lt.on ? 1.12 : 1
                Behavior on scale { Spring { kind: "pop" } }
                Rectangle {
                    visible: lt.kind === "solid"
                    anchors.centerIn: parent
                    width: 38; height: 38; radius: 19
                    color: Theme.themeBg
                }
            }
            // Any other look shows itself (Look.qml, `preview`)
            Loader {
                anchors.centerIn: parent
                sourceComponent: lt.look?.preview ?? null
                onLoaded: item.on = Qt.binding(() => lt.on)
            }

            // Theme: just the symbol - moon or sun
            Text {
                visible: lt.kind === "dark" || lt.kind === "light" || lt.kind === "crt" && Theme.liquid
                anchors.centerIn: parent
                text: lt.kind === "crt" ? "󰍹" : lt.kind === "light" ? "󰖙" : "󰖔"
                color: lt.on ? Theme.accent : Theme.textDim
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                font { family: Theme.font; pixelSize: Theme.liquid ? 46 : 38 }
            }

            // CRT filter: a little monitor - prompt on a dark tube,
            // scanlines across, a vignette and the bezel on its stand. The
            // tube lights up in the accent while the filter is on (the
            // filter keeps the theme's colors)
            Item {
                id: crt
                visible: lt.kind === "crt" && !Theme.liquid
                anchors.centerIn: parent
                width: 58; height: 50
                readonly property color glow: Theme.accent
                readonly property color frame: Theme.trace(Theme.textDim, 0.22)

                Rectangle {   // bezel
                    id: bezel
                    width: parent.width; height: 42
                    radius: 11
                    color: crt.frame
                    border.width: 1
                    border.color: Theme.trace(Theme.textDim, 0.45)

                    Rectangle {   // the tube
                        id: tube
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 8
                        color: "#0b0b0d"
                        clip: true

                        Rectangle {   // phosphor haze behind the text
                            anchors.centerIn: parent
                            width: 34; height: 18
                            radius: 9
                            color: crt.glow
                            opacity: lt.on ? 0.42 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            layer.enabled: crt.visible
                            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 20 }
                        }
                        Text {        // the prompt, glowing
                            anchors.centerIn: parent
                            text: ">_"
                            color: lt.on ? Qt.lighter(crt.glow, 1.25) : Theme.textDim
                            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
                            font { family: Theme.font; pixelSize: 15; bold: true }
                            layer.enabled: crt.visible
                            layer.effect: MultiEffect {
                                shadowEnabled: true
                                shadowColor: crt.glow
                                shadowOpacity: lt.on ? 1 : 0
                                shadowBlur: 0.6
                                shadowHorizontalOffset: 0
                                shadowVerticalOffset: 0
                            }
                        }
                        Column {      // scanlines
                            y: 1
                            spacing: 2
                            Repeater {
                                model: 11
                                Rectangle { width: tube.width; height: 1; color: Qt.rgba(0, 0, 0, 0.38) }
                            }
                        }
                        Rectangle {   // vignette: the tube darkens toward its edge
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.width: 3
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }
                    }
                }
                Rectangle {   // neck
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: bezel.height
                    width: 12; height: 4
                    color: crt.frame
                }
                Rectangle {   // foot
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: bezel.height + 4
                    width: 28; height: 4
                    radius: 2
                    color: crt.frame
                    border.width: 1
                    border.color: Theme.trace(Theme.textDim, 0.3)
                }
            }

            // Contrast: a disc split into background and ink - the themed
            // pair, or pure base and its opposite
            Rectangle {
                visible: pv.disc
                anchors.centerIn: parent
                width: 40; height: 40
                radius: 20
                border.width: 1
                border.color: Theme.trace(Theme.textDim, 0.5)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: lt.kind === "pure" ? Theme.base : Theme.themeBg }
                    GradientStop { position: 0.5; color: lt.kind === "pure" ? Theme.base : Theme.themeBg }
                    GradientStop { position: 0.5001; color: lt.kind === "pure" ? (Theme.lightBase ? "#000000" : "#ffffff") : Theme.accent }
                    GradientStop { position: 1; color: lt.kind === "pure" ? (Theme.lightBase ? "#000000" : "#ffffff") : Theme.accent }
                }
            }

            Rectangle {   // desktop base (surface tiles)
                visible: pv.wall
                anchors.fill: parent
                radius: 10
                border.width: 1
                border.color: Qt.rgba(Theme.solidTextDim.r, Theme.solidTextDim.g, Theme.solidTextDim.b, 0.4)
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: pv.wallA }
                    GradientStop { position: 1; color: pv.wallB }
                }

                Rectangle {   // wallpaper blob, half under the window
                    x: 8; y: 4
                    width: 40; height: 40
                    radius: 20
                    color: Qt.lighter(Theme.solidAccent, 1.7)
                }

                Rectangle {   // solid: dark ring that sets the accent frame off
                    visible: lt.kind === "solid"
                    x: 22; y: 11
                    width: 60; height: 41
                    radius: 9
                    color: Qt.rgba(0, 0, 0, 0.45)
                }

                Rectangle {   // the window
                    x: 24; y: 13
                    width: 56; height: 37
                    radius: 7
                    clip: true
                    // Glass: the dark veil of the real terminals over a
                    // sharp blob. Solid: a heavy accent frame (the
                    // wallpaper shares its hue, so a dark ring sets it off)
                    color: lt.kind === "glass" ? Qt.rgba(0, 0, 0, 0.34)
                        : lt.kind === "blur" ? "transparent"
                        : Theme.surface
                    border.width: lt.kind === "solid" ? 3 : lt.kind === "flat" ? 0 : 1
                    border.color: lt.kind === "solid" ? Theme.solidAccent
                        : pv.inkA(lt.kind === "glass" ? 0.75 : 0.3)

                    // Blur: the wallpaper behind the window, frosted - its
                    // own stretch of the gradient, the blob blurred, a veil
                    Rectangle {
                        visible: lt.kind === "blur"
                        anchors.fill: parent
                        radius: parent.radius
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pv.wallAt(24 / 88) }
                            GradientStop { position: 1; color: pv.wallAt(80 / 88) }
                        }
                    }
                    Item {
                        visible: lt.kind === "blur"
                        x: -16; y: -9   // the blob, in window coordinates
                        width: 40; height: 40
                        layer.enabled: visible
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blur: 1.0
                            blurMax: 24
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 20
                            color: Qt.lighter(Theme.solidAccent, 1.7)
                        }
                    }
                    Rectangle {
                        visible: lt.kind === "blur"
                        anchors.fill: parent
                        radius: parent.radius
                        color: Qt.rgba(0, 0, 0, 0.3)
                        border.width: 1
                        border.color: pv.inkA(0.3)
                    }

                    // Glass: the rim of a thick pane - a faint inner edge,
                    // a lit top line and a sheen across
                    Rectangle {
                        visible: lt.kind === "glass"
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: parent.radius - 3
                        color: "transparent"
                        border.width: 1
                        border.color: pv.inkA(0.22)
                    }
                    Rectangle {
                        visible: lt.kind === "glass"
                        x: parent.radius; y: 1
                        width: parent.width - 2 * parent.radius; height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pv.inkA(0.95) }
                            GradientStop { position: 1; color: pv.inkA(0.2) }
                        }
                    }
                    Rectangle {   // sheen
                        visible: lt.kind === "glass"
                        width: parent.width * 1.4; height: 14
                        x: -12; y: 10
                        rotation: -18
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.5; color: pv.inkA(0.27) }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }

                    Row {         // title dots
                        x: 6; y: 5
                        spacing: 3
                        Repeater {
                            model: 3
                            Rectangle { width: 4; height: 4; radius: 2; color: pv.ink }
                        }
                    }
                    Column {      // text lines
                        x: 6; y: 15
                        spacing: 4
                        Rectangle { width: 34; height: 3; radius: 2; color: pv.ink }
                        Rectangle { width: 22; height: 3; radius: 2; color: pv.ink }
                        Rectangle { width: 28; height: 3; radius: 2; color: pv.ink; opacity: 0.6 }
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: lt.label
            color: lt.on ? (Theme.liquid ? Theme.accent : Theme.text) : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.islandFontSize - 5; bold: lt.on }
            // Glass: chosen is what has a stroke under it, as everywhere
            Rectangle {
                visible: Theme.liquid
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 5 }
                width: lt.on ? 28 : 0
                height: 4
                radius: 2
                color: Theme.accent
                Behavior on width { Spring { kind: "pop" } }
            }
        }
    }
    MouseArea {
        id: ltArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (!lt.dimmed) lt.clicked()
    }
}
