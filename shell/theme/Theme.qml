pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// =============================================================================
// Central theme for the whole shell: colors, type scale, animation tokens and
// the script directory. Defaults: dark + neon blue. Once a wallpaper is set,
// matugen overrides the colors via ~/.local/state/quickshell/colors.json
// (live reload). Surface / contrast / color-scheme state files are watched too.
// =============================================================================
Singleton {
    id: root

    // ---- Paths ----
    readonly property string scripts: Quickshell.env("HOME") + "/.config/isola/scripts"
    // The login screen (greeter.nix) has no home and reads a copy
    readonly property string stateDir: Quickshell.env("QS_STATE_DIR") || Quickshell.env("HOME") + "/.local/state/quickshell"

    // ---- Colors (defaults) ----
    // bg is pinned to a pure base: black for dark palettes, white for light
    // ones - bar pills and islands never take the wallpaper-tinted bg
    // (accents/surfaces still follow it). The base is
    // translucent so the hyprglass layer effect shines through (the qs-bar
    // layer rule in hyprland.lua, the optics in hypr/surfaces.lua).
    readonly property bool lightBase: lightPalette && !night
    property bool lightPalette: false
    property bool night: false           // a look that only exists in the dark (Looks.qml)
    // What the shell is made of (surface-set.sh writes the state file): glass. Other materials
    // are not part of Sukashi; one that was added (services/Looks.qml) says in its material.json
    //   translucent  something shines through   pane  how dense a pane is, 0 to 1
    //   framed       an accent frame around open islands   frosted  the lock blurs by itself
    property string surfaceMode: "glass"
    property var material: ({})
    readonly property bool translucent: surfaceMode === "glass" || material.translucent === true
    // Sukashi is milk glass. Where the plugin does not reach, the lock and the login
    // screen, `plain` turns it off. A look (Looks.qml) brings panes of its own and
    // keeps them, in glass as well (surfaces.lua).
    //
    // MILK: islands, pills and chips of milk glass, and all type a window
    // through it to the wallpaper. What is painted here is a code that survives
    // blending, not a color; liquid-glass/milk.frag reads it. Three things exist:
    //   pane   Theme.bg, only ever over nothing
    //   chip   chip, card, veil(): a control on a pane
    //   window fill, says(): one that is on, chosen, a value: clear glass, tinted, and the
    //          wallpaper behind it in its real place. dye(): a colored chip with a trace of wallpaper
    //   type   text, accent, level(), glass(): white or a pure color, always light,
    //          in the light scheme too. figure for what is as large as a headline,
    //          trace() for tracks and lines
    // What keeps its own colors (covers, app icons) is painted opaque, and what lies
    // on such a picture takes the solid colors.
    property bool plain: false
    readonly property bool milk: surfaceMode === "glass" && !plain && !drawn
    // Letters are glass, colors are dyes: in milk, and in a look that cuts its type from glass itself
    readonly property bool clearType: milk || skin.clearType === true
    function glass(c) { return milk ? type(c, 1) : skin.glass ? skin.glass(c) : c; }
    function ice(c) { return milk ? type(c, quiet) : skin.ice ? skin.ice(c) : c; }
    // The ground of a card, a chip, a field
    function veil(c, a) { return milk ? Qt.alpha(chip, chip.a * Math.min(1, 5 * a)) : skin.veil ? skin.veil(c, a) : Qt.rgba(c.r, c.g, c.b, a); }
    // Milk: every step of a value on a sheet draws the whole sheet. Values glide while somebody is
    // at it, and step when nobody has moved the pointer for a while (ModalSheet.qml)
    property bool attended: true
    readonly property bool glide: !milk || attended

    // milk.frag knows these numbers, and more so the ratio of color to alpha of each
    readonly property color pane: Qt.rgba(0, 0, 0, 0.30)
    readonly property color chip: Qt.rgba(0, 0, 0, 0.2857)
    // The pointer's own chip on a surface. In the light one chip is brighter than the pane and two are darker:
    // on a surface that is less than one it only fills that up, or it would flash bright on its way
    // (not all of it: the rest is the light the pointer carries, beam() in milk.frag)
    function hoverOn(under) {
        const a = under?.color?.a ?? 0;
        return lightBase && a > 0.01 && a < chip.a - 0.02 ? Qt.rgba(0, 0, 0, 1 - (1 - chip.a) / (1 - a)) : Qt.alpha(chip, 0.62 * chip.a);
    }
    readonly property color chosen: Qt.rgba(0, 0, 0, 0.49)  // one chip as dense as two: chosen, but without a color
    readonly property real quiet: 0.62   // type that steps back
    // Special kinds of type are told by a channel that is 0. No other type has one, and nothing
    // that fades, blends or is rounded to eight bits on the way comes by there
    // Digits and signs large enough to hold a picture: milk.frag looks right through
    // them. From about 80 px on, extra bold
    readonly property color figure: milk ? Qt.rgba(1, 0, 0, 0.9) : text
    // A headline, 24 to 60 px: one slow run of the wallpaper's light along the line
    readonly property color headline: milk ? Qt.rgba(0, 1, 0, 0.9) : text
    // A large reading: the picture as long as all is well (`t` as in level()), then the color that warns. A look
    // without clear type shows it in `plain`
    // A compact reading needs consistent ink across all its digits. Only
    // display-sized values have room to show a wider part of the picture.
    function reading(t, plain, pixels) {
        if (!milk) return plain;
        if (pixels < 48) return t > 0.3 ? level(t) : text;
        return t > 0.3 ? loud(status(t)) : figure;
    }
    // Type on a dyed chip: the material inks it dark, whatever it is painted in
    readonly property color onDye: Qt.rgba(1, 1, 1, 0.9)
    // A headline that leans toward a color, and a sign as large as a figure, through which the
    // wallpaper is seen in that color: the highest channel is 1, the lowest 0, and the one
    // between them says the hue, in the lower half for the one, in the upper one for the other
    function lean(c) { return milk ? hued(c, 0.14, 0.32, headline) : c; }
    function loud(c) { return milk ? hued(c, 0.56, 0.44, figure) : c; }
    function hued(c, from, span, gray) {
        const m = Math.max(c.r, c.g, c.b, 0.02), low = Math.min(c.r, c.g, c.b);
        if (m - low < 0.08 * m) return gray;
        const f = v => v === low ? 0 : v === m ? 1 : from + span * (v - low) / (m - low);
        return Qt.rgba(f(c.r), f(c.g), f(c.b), 0.9);
    }
    // A color at full strength: its brightest channel is 1
    function type(c, strength) {
        const m = Math.max(c.r, c.g, c.b), f = v => Math.max(v / m, 0.14);
        return m < 0.02 ? Qt.rgba(1, 1, 1, 0.9 * strength) : Qt.rgba(f(c.r), f(c.g), f(c.b), 0.9 * strength);
    }
    // A chip dyed in it, and what is written on it is seen through (a button in the bar under the pointer). Never quite gray: its color tells it from the edge of a white letter
    function dye(c) {
        const m = Math.max(c.r, c.g, c.b, 0.02), low = Math.min(c.r, c.g, c.b) / m;
        const f = v => 0.2593 * (low > 0.84 ? 1 - 0.16 * (1 - v / m) / (1 - low) : Math.max(v / m, 0.26));
        return low > 0.98 ? Qt.rgba(0.218, 0.238, 0.2593, 0.7714) : Qt.rgba(f(c.r), f(c.g), f(c.b), 0.7714);
    }
    // ---- what is clear glass: here, and how strongly it is tinted at the top of milk.frag ----
    // Whatever is on, chosen or a value, and what is colored because the color means something. Without
    // it all of them are colored chips
    readonly property bool windows: true
    // Clear glass is a dye with a channel that is 0. Lightly tinted, what is on: the picture first, then its color
    function window(c) { return milk ? windows ? pierced(hued(c, 0.14, 0.32, figure)) : dye(c) : c; }
    // Strongly, a color that says something (warm light, a full disk, power off): the color first
    function says(c) { return milk ? windows ? pierced(hued(c, 0.56, 0.44, figure)) : dye(c) : c; }
    // Not tinted at all
    readonly property color open: windows ? pierced(figure) : chosen
    function pierced(c) { return Qt.rgba(0.2593 * c.r, 0.2593 * c.g, 0.2593 * c.b, 0.7714); }
    // The warm light of the evening: lighter and warmer than the yellow of the status scale
    readonly property color warm: "#ffcb45"

    // A track, a grid line: something thin that has to stay
    function trace(c, a) { return milk ? type(c, Math.min(0.62, 1.5 * a)) : skin.trace ? skin.trace(c, a) : Qt.rgba(c.r, c.g, c.b, a); }
    // A color that only glows on the desk: `a` is 0..1
    function fog(c, a) { return milk ? Qt.rgba(0, 0, 0, 0) : Qt.rgba(c.r, c.g, c.b, 0.06 * Math.min(1, a)); }
    // From one color to another, alpha included
    function blend(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t); }

    // Accent frame around open islands (and active windows in Hyprland)
    readonly property bool framed: material.framed === true
    // High contrast (opaque materials only): pure base instead of the wallpaper
    // theme bg - toggle-contrast.sh writes the state file
    property bool highContrast: true
    // The user's chosen color scheme (toggle-theme.sh state file). lightBase
    // follows the generated palette a moment later; these flip instantly.
    property string colorScheme: "dark"
    readonly property bool lightScheme: colorScheme === "light"
    // CRT screen filter over everything (toggle-crt.sh state file)
    property bool crtFilter: false
    // The look of the shell (bar-style.sh state file): "pills" is Sukashi, anything else one that was
    // added. services/Looks.qml loads it and hands its values in as `skin`; without one everything
    // below is as written here
    property string barStyle: "pills"
    property bool drawn: false           // is there one?
    property var skin: ({})
    // What a look acts out on the desk (toggle-effects.sh state file, Stage.qml)
    property bool effects: true
    // Rounded screen corners (toggle-corners.sh state file, ScreenCorners.qml)
    property bool screenCorners: false
    // Until there is a palette (first login): the one of the default wallpaper
    property color themeBg: "#181115"   // matugen bg, kept for normal contrast
    // Pure base of the current scheme
    readonly property color base: lightBase ? "#ffffff" : "#000000"
    readonly property color bg: {
        if (milk) return pane;
        if (skin.bg) return skin.bg;
        // A look in glass: only a breath of the base, the plugin's material
        // (tones, tint, lens) does the rest
        if (surfaceMode === "glass") return Qt.rgba(base.r, base.g, base.b, 0.14);
        return paneBg;
    }
    // The same where the plugin draws nothing behind it (lock and login screen)
    readonly property color paneBg: {
        if (surfaceMode === "glass") return Qt.rgba(base.r, base.g, base.b, 0.26);
        if (material.pane !== undefined) return Qt.rgba(base.r, base.g, base.b, material.pane);
        return highContrast ? base : themeBg;
    }
    // Sheet background of the fullscreen modals (shortcuts, activity)
    readonly property color sheetBg: milk ? pane : skin.sheetBg ?? Qt.rgba(base.r, base.g, base.b, lightBase ? 0.96 : 0.93)
    // The wallpaper's colors; a look can bring its own
    readonly property QtObject palette: QtObject {
        property color surface: "#251d21"
        property color surfaceAlt: "#30282b"
        property color text: "#eedfe3"
        property color textDim: "#d4c2c8"
        property color accent: "#fcb0d6"
        property color accentFg: "#521d3c"
        property color accentNext: "transparent"
        property color danger: "#ffb4ab"
        property color dangerFg: "#690005"
    }
    readonly property color surface: milk ? chip : skin.surface ?? palette.surface
    readonly property color surfaceAlt: milk ? chip : skin.surfaceAlt ?? palette.surfaceAlt
    // Opaque, for what lies on a picture. Everywhere else glass wears them its
    // own way: clear, or in the pure color; a tinted gray would only look dirty
    readonly property color solidText: skin.text ?? palette.text
    readonly property color solidTextDim: skin.textDim ?? palette.textDim
    readonly property color solidAccent: skin.accent ?? palette.accent
    // In milk red says stop. An accent as red as that gives way to the next color of the wallpaper
    // (theme-gen.sh), or where the palette is older than that, steps aside to the nearer side
    readonly property color ownAccent: {
        const h = solidAccent.hslHue * 360, off = (h - 4 + 540) % 360 - 180;
        // Keep pale rose from the wallpaper. Its blue component separates
        // it from alarm red, especially in the lightly tinted glass.
        if (solidAccent.hslSaturation < 0.12 || h < 0 || Math.abs(off) > 20
                || (off < -15 && solidAccent.hslLightness > 0.75)) return solidAccent;
        return palette.accentNext.a > 0 ? palette.accentNext
            : Qt.hsla(((off < 0 ? 332 : 34) % 360) / 360, solidAccent.hslSaturation, solidAccent.hslLightness, 1);
    }
    readonly property color solidAccentFg: skin.accentFg ?? palette.accentFg
    readonly property color solidDanger: skin.danger ?? palette.danger
    readonly property color solidDangerFg: skin.dangerFg ?? palette.dangerFg
    readonly property color clear: milk ? "#ffffff" : lightBase ? "#0d1116" : "#ffffff"
    readonly property color text: clearType ? glass(clear) : solidText
    readonly property color textDim: clearType ? ice(clear) : solidTextDim
    readonly property color accent: glass(milk ? ownAccent : solidAccent)
    readonly property color danger: clearType ? level(1) : solidDanger
    // What is on, chosen or to be pressed: filled, with ink on top
    readonly property color fill: milk ? window(ownAccent) : skin.fill ?? solidAccent
    readonly property color dangerFill: milk ? says(levelStops[3][1]) : skin.dangerFill ?? solidDanger
    readonly property color idle: clearType ? textDim : solidText       // a switch that is off
    // A sign engraved in clear glass: milk.frag gives it its depth
    readonly property color etched: milk ? chip : Qt.rgba(0, 0, 0, 0)
    readonly property color accentFg: milk ? onDye : clearType ? accent : solidAccentFg
    readonly property color dangerFg: milk ? onDye : clearType ? danger : solidDangerFg

    // Status scale of the bar pills, independent of the wallpaper: 0 = green
    // (all well), over yellow and orange to 1 = red. Blends in between.
    readonly property var levelStops: (lightBase
        ? [[0, "#1f8a4c"], [0.35, "#947000"], [0.65, "#b85a00"], [1, "#c8281e"]]
        : [[0, "#6fdc8c"], [0.35, "#f2d45c"], [0.65, "#ff9f4a"], [1, "#ff5d52"]])
        .map(([at, c]) => [at, Qt.color(c)])
    function level(t) {
        // Milk: all well is hardly a color, it only gets strong when something wants to be seen
        if (milk) return type(blend(clear, status(t), 0.34 + 0.66 * Math.min(1, Math.max(0, t) / 0.6)), 1);
        return glass(status(t));
    }
    function status(t) {
        const s = levelStops, v = Math.min(1, Math.max(0, t));
        const i = Math.max(1, s.findIndex(p => v <= p[0]));
        const [a, ca] = s[i - 1], [b, cb] = s[i], f = (v - a) / (b - a);
        return Qt.rgba(ca.r + (cb.r - ca.r) * f, ca.g + (cb.g - ca.g) * f, ca.b + (cb.b - ca.b) * f, 1);
    }

    // The ways to leave: lock clear, log out in the accent, sleep yellow, restart orange, off red
    function leaving(action) {
        const at = ({ suspend: 0.35, reboot: 0.65, poweroff: 1 })[action];
        if (milk && at < 1) return at < 0.5 ? type(warm, 1) : type(Qt.color("#ff8a2b"), 1);
        return at !== undefined ? glass(status(at)) : action === "logout" ? accent : text;
    }
    // Milk: the sign itself, and the disc behind it. To lock is not to leave: that one is not tinted
    function exitSign(action) { return action === "lock" ? figure : loud(leaving(action)); }
    function exitDisc(action) { return action === "lock" ? open : says(leaving(action)); }

    // Surface of the cards and quiet buttons in the quick settings: a deeper
    // shade of the accent, laid on thinly. A light gray (textDim) over the
    // dark base turns the hue of the theme into gray.
    readonly property color cardInk: Qt.hsla(Math.max(0, accent.hslHue), 0.8 * accent.hslSaturation, lightBase ? 0.45 : 0.64, 1)
    readonly property color card: milk ? chip : skin.card ?? veil(cardInk, 0.19)
    readonly property color cardTrack: milk ? chip : skin.cardTrack ?? veil(cardInk, 0.27)   // sliders

    readonly property color hoverBg: milk ? chip : skin.hoverBg ?? Qt.rgba(accent.r, accent.g, accent.b, 0.16)

    // Fullscreen modal scrim and the fixed light-on-dark ink used on it
    // (independent of the color scheme)
    readonly property color scrim: Qt.rgba(0, 0, 0, clearType ? 0 : 0.7)
    readonly property color scrimInk: clearType ? text : "#ffffff"
    readonly property color scrimInkDim: clearType ? textDim : Qt.rgba(1, 1, 1, 0.6)

    // ---- Typography & metrics ----
    // Glass: the same letters, with signs of its own (liquid-glass/font.py)
    // A live checkout may be ahead of the installed font package.
    readonly property string glassFont: Qt.fontFamilies().includes("Sukashi Glass") ? "Sukashi Glass" : "Isola Glass"
    readonly property string font: clearType ? glassFont : skin.font ?? "JetBrainsMono Nerd Font"
    readonly property string headFont: clearType ? font : skin.headFont ?? font     // titles, large figures
    readonly property string eyebrowFont: clearType ? font : skin.eyebrowFont ?? headFont           // small labels
    readonly property int fontSize: skin.fontSize ?? 17
    // Islands render larger type than the bar
    readonly property int islandFontSize: 20
    // Type scale for island/modal content
    readonly property int fontEyebrow: islandFontSize - 6
    readonly property int fontCaption: islandFontSize - 4
    readonly property int fontBody: islandFontSize
    readonly property int fontTitle: islandFontSize + 4
    readonly property int fontDisplay: 40
    // Corners: islands and the cards inside them (concentric with the 18px
    // margin between the two); pills and discs are always 999
    readonly property int islandRadius: skin.islandRadius ?? 32
    readonly property int cardRadius: corner(20)
    readonly property int pill: skin.pill ?? 999
    function corner(r) { return Math.min(r, skin.corner ?? r); }
    // The same on a sheet. Milk: many flat panes side by side, and not a row of cushions
    readonly property real slabK: 0.55
    function slab(r) { return milk ? Math.round(slabK * r) : corner(r); }
    // Shared width of the wide center islands (calendar, weather, media):
    // a little more than the center pill at its widest, so they look the
    // same whether music plays or not
    readonly property int islandWide: 880
    // 16px air above and below the 44px pills (half the 32px window gaps)
    readonly property int barHeight: 76

    // ---- Animation tokens (ms) ----
    readonly property int animFast: 80      // hover cues, small fades
    readonly property int animBase: 130     // state changes, crossfades
    // Fullscreen modals (sheets, picker, power confirm) take a calmer
    // pace than the islands: they cover the whole screen
    readonly property int animSheet: 180

    // ---- Motion: springs ----
    // Anything that moves or scales is a spring, specified like Apple's
    // (response in s, damping fraction) and shared with the compositor
    // (hyprland.lua). QML can't run Hyprland's physics, so each spring is
    // sampled into a bezier spline with its settle time as duration
    // (`spring-curve.py <response> <damping>`). Use them through Spring.qml:
    //   Behavior on scale { Spring { kind: "press" } }
    // Tuned to feel instant: ~100ms to 90 % of the way, still by ~160ms.
    // pop    0.22 / 0.85  small things appearing (~1 % overshoot)
    // snappy 0.18 / 0.92  moving: the workspace capsule, sliders
    // smooth 0.16 / 1.00  islands opening and closing: no overshoot
    // press  0.14 / 0.75  hover and press feedback: quick, a little lively
    // sheet  0.24 / 1.00  fullscreen modals arriving: calmer than islands, no overshoot
    readonly property var springs: ({
        pop: { ms: 295, curve: [0.0333, 0, 0.0667, 0.1083, 0.1, 0.2202, 0.15, 0.3879, 0.2, 0.565, 0.25, 0.6846, 0.3333, 0.8838, 0.4167, 0.9514, 0.5, 0.981, 0.6667, 1.0402, 0.8333, 1, 1, 1] },
        snappy: { ms: 205, curve: [0.0333, 0, 0.0667, 0.0789, 0.1, 0.1661, 0.15, 0.297, 0.2, 0.447, 0.25, 0.5606, 0.3333, 0.7499, 0.4167, 0.8519, 0.5, 0.9077, 0.6667, 1.0193, 0.8333, 1, 1, 1] },
        smooth: { ms: 231, curve: [0.0333, 0, 0.0667, 0.1194, 0.1, 0.2301, 0.15, 0.3962, 0.2, 0.5552, 0.25, 0.6617, 0.3333, 0.8392, 0.4167, 0.9039, 0.5, 0.9407, 0.6667, 1, 0.8333, 1, 1, 1] },
        sheet: { ms: 330, curve: [0.0333, 0, 0.0667, 0.1095, 0.1, 0.2144, 0.15, 0.3717, 0.2, 0.5279, 0.25, 0.6355, 0.3333, 0.8149, 0.4167, 0.8879, 0.5, 0.9292, 0.6667, 1, 0.8333, 1, 1, 1] },
        // Glass is heavier than a pill, and moves like it: a scene of the glass look
        // comes in on these (liquid/Rise.qml, Flight.qml)
        // glide  0.55 / 0.86  into place, with a breath of overshoot
        // float  0.75 / 0.92  what is large, or far back
        // touch  0.30 / 0.70  under the pointer
        glide: { ms: 700, curve: [0.0333, 0, 0.0667, 0.0981, 0.1, 0.2023, 0.15, 0.3587, 0.2, 0.5292, 0.25, 0.6489, 0.3333, 0.8483, 0.4167, 0.9289, 0.5, 0.9663, 0.6667, 1.0411, 0.8333, 1, 1, 1] },
        float: { ms: 753, curve: [0.0333, 0, 0.0667, 0.0623, 0.1, 0.1358, 0.15, 0.246, 0.2, 0.3809, 0.25, 0.4902, 0.3333, 0.6724, 0.4167, 0.7906, 0.5, 0.8602, 0.6667, 0.9994, 0.8333, 1, 1, 1] },
        touch: { ms: 437, curve: [0.0267, 0, 0.0533, 0.0856, 0.08, 0.1879, 0.12, 0.3412, 0.16, 0.5275, 0.2, 0.6649, 0.2533, 0.8481, 0.3067, 0.9527, 0.36, 1.001, 0.4233, 1.0583, 0.4867, 1.0497, 0.55, 1.0392, 0.7, 1.0143, 0.85, 1, 1, 1] },
        // Clear glass that opens in milk: it sets off at once and comes to rest softly (response 0.30, damping 1)
        opening: { ms: 404, curve: [0.0333, 0, 0.0667, 0.1055, 0.1, 0.2079, 0.15, 0.3615, 0.2, 0.5164, 0.25, 0.6243, 0.3333, 0.8042, 0.4167, 0.8806, 0.5, 0.9239, 0.6667, 1, 0.8333, 1, 1, 1] },
        press: { ms: 196, curve: [0.0267, 0, 0.0533, 0.0787, 0.08, 0.1726, 0.12, 0.3135, 0.16, 0.4853, 0.2, 0.6159, 0.2533, 0.79, 0.3067, 0.8981, 0.36, 0.9552, 0.4233, 1.023, 0.4867, 1.0296, 0.55, 1.0283, 0.7, 1.0252, 0.85, 1, 1, 1] }
    })

    function _apply(json) {
        try {
            const c = JSON.parse(json);
            // c.bg only decides dark vs light - the shell base snaps to
            // pure black or pure white instead of the tinted matugen bg
            if (c.bg) {
                root.themeBg = c.bg;
                const col = Qt.color(c.bg);
                const luma = 0.299 * col.r + 0.587 * col.g + 0.114 * col.b;
                root.lightPalette = luma > 0.5;
            }
            if (c.surface) root.palette.surface = c.surface;
            if (c.surfaceAlt) root.palette.surfaceAlt = c.surfaceAlt;
            if (c.text) root.palette.text = c.text;
            if (c.textDim) root.palette.textDim = c.textDim;
            if (c.accent) root.palette.accent = c.accent;
            root.palette.accentNext = c.accentNext || "transparent";
            if (c.onAccent) root.palette.accentFg = c.onAccent;
            if (c.danger) root.palette.danger = c.danger;
            if (c.onDanger) root.palette.dangerFg = c.onDanger;
        } catch (e) {
            console.log("Theme: colors.json unreadable, using defaults");
        }
    }

    FileView {
        path: root.stateDir + "/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root._apply(text())
        // File does not exist yet -> defaults, no error
        onLoadFailed: {}
    }

    // Surface look (surface-set.sh): drives the base and the island frame
    FileView {
        path: root.stateDir + "/surface-mode"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const mode = text().trim();
            added.mode = /^[a-z0-9-]+$/.test(mode) && mode !== "glass" ? mode : "";
            if (added.mode === "") { root.material = {}; root.surfaceMode = "glass"; }
        }
        onLoadFailed: {}
    }

    // A material that was added. One that is not there any more is glass
    FileView {
        id: added
        property string mode: ""
        path: mode === "" ? "" : Quickshell.env("HOME") + "/.config/isola/looks/materials/" + mode + "/material.json"
        printErrors: false
        function put(m, name) { root.material = m; root.surfaceMode = name; }
        onLoaded: if (mode !== "") { try { put(JSON.parse(text()), mode); } catch (e) { console.warn("Material " + mode + ": " + e); put({}, "glass"); } }
        onLoadFailed: put({}, "glass")
    }

    // High-contrast mode (toggle-contrast.sh)
    FileView {
        path: root.stateDir + "/contrast-mode"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.highContrast = text().trim() !== "normal"
        onLoadFailed: {}
    }

    // Dark/light scheme choice (toggle-theme.sh)
    FileView {
        path: root.stateDir + "/color-scheme"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.colorScheme = text().trim() === "light" ? "light" : "dark"
        onLoadFailed: {}
    }

    // Look of the bar (bar-style.sh)
    FileView {
        path: root.stateDir + "/bar-style"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const look = text().trim();
            root.barStyle = /^[a-z0-9-]+$/.test(look) ? look : "pills";
        }
        onLoadFailed: {}
    }

    // CRT filter (toggle-crt.sh)
    FileView {
        path: root.stateDir + "/crt-filter"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.crtFilter = text().trim() === "on"
        onLoadFailed: {}
    }
    // Acts on the desk (toggle-effects.sh)
    FileView {
        path: root.stateDir + "/effects"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.effects = text().trim() !== "off"
        onLoadFailed: {}
    }
    // Rounded screen corners (toggle-corners.sh)
    FileView {
        path: root.stateDir + "/screen-corners"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.screenCorners = text().trim() === "on"
        onLoadFailed: {}
    }
}
