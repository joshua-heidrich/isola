# The desktop in detail

How the parts work and why they are built this way. Options and installation:
[README](../README.md).

## Session

The desktop is a systemd-managed session via [uwsm](https://github.com/Vladimir-csp/uwsm)
(`programs.hyprland.withUWSM`). The login screen's **Hyprland** entry
runs Hyprland as `wayland-wm@Hyprland.service`; once the compositor is up,
`graphical-session.target` activates and everything else hangs off it.
The package's plain entry starts the bare compositor with none of this, so
the login screen leaves it out.

- **Login screen** (`modules/greeter.nix`, `shell/greeter.qml`): greetd
  with the shell's own greeter, the lock screen's look plus the session choice
  (Hyprland, GNOME) at the bottom left and suspend / restart / power off at
  the bottom right; the last user and session are remembered. It runs as the
  `greeter` user in a bare Hyprland, from the Nix store, so a change needs a
  rebuild. Wallpaper, palette, surface look, display scale and HDR come from a
  copy in `/var/lib/greeter-look` (`greeter-look.service` at boot,
  `greeter-look-refresh.path` when they change). Screen off after 8 minutes,
  suspend after 15, like the session.
  - If the greeter is not up within 20 s or dies, tuigreet (a text login)
    takes over; `Ctrl+Alt+F2` is a plain console login. Logs:
    `journalctl -b -t greeter -t greeter-ui`.
  - Preview without logging in: `qs -p ~/.config/quickshell/greeter.qml`
    ("wrong" fails, anything else closes it). In a VM, from boot to the
    session and back: `nix build .#checks.x86_64-linux.greeter -L`, also
    `greeter-fallback` and `greeter-gnome`.
  - GNOME's own lock screen needs GDM, so the GNOME session does not lock.

- **Wallpapers** live in `~/Pictures/wallpapers`; `Super+Ctrl+Space` opens
  the picker. A video there (webm, mp4, mkv, mov, gif) is a live wallpaper and
  loops without sound. A picture and a video of the same name (`isola.jpg`,
  `isola.mp4`) are one wallpaper in two versions, and so is a video alone,
  with its first frame as the still one: the tile has a switch, Still or Live
  (`L` on the keyboard; `wallpaper-set.sh <file> still|live`). The still
  version is the wallpaper for everything (awww, palette, lock and login
  screen; state file `wallpaper`), and with Live
  `live-wallpaper.service` plays the video above it (state file
  `wallpaper-live`; `shell/wallpaper.qml`, a
  Quickshell instance of its own that only runs with a live wallpaper). It
  rests behind a fullscreen window or a sheet that covers it, on the lock
  screen and on battery. Up to
  960 pixels of width count as pixel art and are enlarged with hard edges.
  State: `qs -p ~/.config/quickshell/wallpaper.qml ipc call livewallpaper state`.
  How Isola's own were made: `assets/wallpapers/`. Every scene is a function
  of the moment in its loop, the still version is moment 0, so switching
  between the two shows no seam. They need Python with numpy, pillow and
  moderngl (a GPU), ffmpeg, and Blender for the coast and the city.

- **Autostart = user units** (`systemd.user.services` in `modules/home.nix`, all
  `WantedBy=graphical-session.target` and Hyprland-only via
  `ConditionEnvironment`): `awww-daemon`, `wallpaper-restore`, `live-wallpaper`,
  `quickshell`, `panel-watch`, `cliphist-text`/`-image`, plus `hypridle` from
  `services.hypridle` and `hyprsunset` (night light, started on demand).
  Inspect/restart with the usual tools:
  `systemctl --user status quickshell`, `journalctl --user -u panel-watch -f`,
  `~/.config/isola/scripts/qs-restart.sh` (= `systemctl --user restart quickshell`).
- **Apps run as their own units**: binds and scripts launch with
  `uwsm app -- <cmd>` (the `app` prefix in `hyprland.lua`) and the launcher
  hands desktop entries to `uwsm app`. Apps land in `app-graphical.slice`
  (`systemd-cgls --user`), so a crash or a shell restart never takes them
  down. A bare binary started this way cannot be found with `pgrep -x`
  (the kernel names it after its truncated path), which is why toggled
  daemons are units and `capture.sh` keeps wf-recorder's pid in a file.
- **Environment** lives in `~/.config/uwsm/env` (+ `env-hyprland`),
  generated from `modules/home.nix`: `export KEY=VAL`, sourced before the
  compositor starts and exported to the systemd user manager, so units and
  `uwsm app` see the same variables as Hyprland. The `env` keyword in the
  Hyprland config only reaches the compositor's direct children.
- **Caffeine** (`Super+Ctrl+I`, quick settings) stops/starts
  `hypridle.service`, **night light** (`Super+Ctrl+N`) starts/stops
  `hyprsunset.service`; killing the processes would just make systemd
  restart them. The bar polls `systemctl --user is-active` for both.
- **Log out** via the power menu / quick settings (`session-logout.sh` =
  `uwsm stop`, falling back to the compositor's exit only outside a uwsm
  session). Never use Hyprland's `exit` dispatcher or kill the compositor
  in the managed session - it skips the ordered shutdown of the units. The
  power actions in quick settings all confirm through the big overlay.
- The Hyprland config itself starts only `uwsm finalize`: exporting the
  compositor's variables to systemd is the session manager's job.

## Hyprland config (Lua)

The config is `config/hypr/hyprland.lua`, installed by home-manager:
`modules/home.nix` fills in the `@...@` marks from the options, appends
`isola.hyprland.extraConfig` and loads the hyprglass plugin on start, and the plugin re-runs the config once it
is up - hence the `if hl.plugin.hyprglass` guard). The desktop test
runs the finished file through Hyprland.

Runtime changes work differently from the hyprlang `.conf` format, which most
documentation still describes:

- `hyprctl keyword` does not exist for Lua configs. Scripts use
  `hyprctl eval '<lua>'` (`hl_eval` in `lib.sh`), e.g.
  `hl.config({ decoration = { inactive_opacity = 1.0 } })` or
  `hl.monitor({ ... })`.
- `hyprctl dispatch` takes a Lua dispatcher expression, e.g.
  `hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'` (`hl_dispatch`,
  `focus_ws`, `focus_window` in `lib.sh`). The bar's workspace pills do
  the same through Quickshell's Hyprland IPC.
- hyprglass is configured through `hl.plugin.hyprglass.config({ ... })`,
  also at runtime (theme tint, surface look). Global values apply live to
  windows and layers; presets and layer rules (`hg.preset`, `hg.layer`)
  only commit on a config reload. That is why the surface looks are full
  sets of global values in `config/hypr/surfaces.lua`: `hyprland.lua`
  loads it and applies the saved mode on start and on every reload, and
  `surface-set.sh` loads it through `hyprctl eval` to switch live. The
  shell's own preset (`shell_glass`; blur uses the windows' values) is
  registered while the config loads and picked live through the global
  `layers.preset`;
  the `qs-bar` layer rule names no preset, since that one would win.

### The glass

`modules/hyprglass.nix` builds the plugin with `liquid-glass/`:

Windows are panes. For the shell, glass comes in two looks, both under Quick
Settings › Appearance › Design: *Isola* (`bar-style` = `pills`, `Theme.milk`) and
*Scenes* (`scenes`, `Theme.liquid`), which only exists in glass and is the plain
Isola under the other surfaces.

#### Isola: milk

Islands, chips and sheets are milk glass, and the type on them is clear glass:
**it shows the wallpaper and nothing else**, no window, pane or shadow. There are
three steps and no more: island, chip, type. Nothing is painted on.

- The shell only paints a code, `milk.frag` reads it back: black with alpha 0.30 is
  a pane, a chip on it comes to 0.50, a dyed chip to 0.70, type is drawn with 0.90,
  and what is opaque is a picture and stays as it is (`Theme.qml` has the values).
- `Milk.cpp` holds the wallpaper, sharp and blurred, and takes it again only when a
  layer behind the windows has drawn. A pane is that blur; only where a window lies
  behind it, what is really there is blurred instead.
- Large figures (`Theme.figure`) hold a picture. Straight behind the bar is mostly an
  empty sky, so they look at the best part of the wallpaper, where light, dark and
  color change most (`light.frag` finds it), and show it much smaller than it is.
- The tone of a pane is limited, so that type on it reads on every wallpaper.
- The color of type says what kind it is, by what little it lacks to white: a figure,
  a headline (one slow run of the wallpaper's light along the line), a headline that
  leans toward a color (`Theme.lean()`), or type on a dyed chip (`Theme.onDye`, dark
  ink; use it for everything that stands on `Theme.dye()`).
- A chip on a chip is told from a dyed one by its density alone (0.643). A chip that
  is chosen but has no color takes `Theme.chosen`; do not invent densities of your
  own, type on them is misread. A third chip on a lit one is one too many.
- What covers the screen is a sheet (`ModalSheet`): its tone is the wallpaper's hue
  with one soft glow, no window shows through. It fades as one layer. Quick settings
  are such a sheet here (`ControlSheet`), and keep their panel on every other surface.
- A large draw comes in two passes: `BARE` draws what is only pane, chip or picture
  and marks it in the stencil, the full shader does the rest. Whatever keeps a pixel
  from being recognized as bare makes a sheet three times as expensive.
- In HDR the drawing is first brought back to the eight bits the shell painted, the
  black that Hyprland lifts included (`FILM`, mode 7).
- A sheet opens and closes by a number in its corner (`liquid/Arrival.qml`): the plugin
  lets the milk come first and the content after it. Animating the opacity of the whole
  sheet instead would change every code on it. For the same reason a list that fades does
  it with `CodeFade`, which keeps the codes and thins out the coverage.
- What is on, chosen or a value is clear glass: the wallpaper itself in its real place,
  tinted (`Theme.window()`, and `Theme.says()` where the color means something). Its code
  is a dye with a channel that is 0. How strong the tint is stands at the top of
  `milk.frag`; `Theme.windows = false` makes colored chips of all of them again.
- What does something right away when it is clicked in the bar (the update button) has the
  hover of all the others, but dyed in its own color, and icon and number are holes in it
  through which the wallpaper is seen (`Hotspot.tone`, `Theme.dye()`). While progress fills
  the pill it is the plain hover: a dye over a dye cannot be read apart.
- What is not on is a window as well, on a sheet: a chip there shows the same wallpaper in
  the same place, dark (`dimmed()` in `milk.frag`; pale in the light scheme). On and off are
  two lights on one picture, and nothing has a bulge. On an island a chip stays milk.
- A card with a `sign` (`quicksettings/LineSign.qml`: Internet, Bluetooth) has it large on
  the left, on or off. Off it is written, on it is engraved in the glass: `Theme.etched`, a
  whole chip on a window, which `milk.frag` gives a matt ground, a shade at the upper edge
  and a light behind the lower.
- Clear glass moves instead of changing color: a switch opens from its sign
  (`quicksettings/Opening.qml`), a choice runs over (`SegmentedPill`), the
  pane under the chosen vital and the mark of a list glide (`Glide.qml`). A slider does not: held, its end is where the pointer is (`Tide.qml`). Under it type is inked dark by the shader, pixel
  by pixel, so nothing in the shell has to time that.
- A sheet fades in and out as one, from a little in front of its place
  (`Arrival.qml`). From sheet to sheet the milk stays and only what is on it changes
  (`Scenes.handing`); an island that is open hands its body to the next one.
- The wallpaper shows in type, signs, small controls and lines, never in a wide area. A
  graph is a line of clear glass over next to nothing (`monitor/Trace.qml`). It is
  drawn solid in a layer and made clear as a whole, or its joints would show, and that
  layer has the resolution of the screen, whatever scale the sheet has.
- A graph glides: a reading enters beyond the right edge, the path is built once for it
  and only moved in between (`services/Beat.qml` steps in whole frames, and only while a
  graph is on the screen).
- Panes on a sheet are flat: no light band, a hairline on top, small corners
  (`Theme.slab()`, and `SLAB` at the top of `milk.frag`). A list gets no box at all but
  hairlines of one pixel that begin where the text does (`Ruled.qml`, `Hairline.qml`).
- A sheet that was called from the settings or the update sheet leads back there
  (`lead()` and `goBack()` in `shell.qml`): emit `dismissed()` for Esc and for a click beside
  it, and leave the closing to the owner.
- Codes never reach the screen: the plugin draws a layer of them, its snapshot while it
  fades out included, or nobody does.
- The light at the pointer is the plugin's (`beam()`): it costs a redraw of the 260 px
  around it and none of the shell. Never lay a second hover chip over a dye.
- `Theme.attended` is false when nobody has moved the pointer over a sheet for a while:
  whatever only moves to be looked at (the cursor in a search field) rests then.

##### Terminals

A terminal is a pane too, and its type is clear glass (`Terminal.cpp`,
`terminal.frag`). Which windows, says `terminals` in `surfaces.lua`: classes separated
by commas. Every other window stays as it is, and so do all looks but Isola in glass.

- The plugin takes the place of the element that draws the window: the same buffer in the
  same frame, no copy. It reads coverage and color of every pixel off the alpha, so the
  terminal has to be translucent (`background_opacity 0.30`, `surface-set.sh`).
- The default color and the grays become a slow run of two light colors of the wallpaper
  over the window. A color of the palette keeps its hue. Nothing falls under 7 : 1
  (default), 4.5 : 1 (colors and dim type); measure after every change of a tone.
- Opaque cells hide what they stand on. Known colors become dyed glass: the palette, the
  selection and the active tab. They are handed over in `terminal_dyes` (`lib.sh`);
  the selection has a color of its own that only serves as a mark (`terminal_mark`).
  Reverse video and gray cells are recognized as well. Everything else opaque (pictures,
  emoji, the cursor) stays.
- The page color of common themes is let through by kitty itself
  (`transparent_background_colors`, seven at most). A program whose page is another
  color keeps its solid board: give it a transparent background, or put the color there.
- Known limits. A ground in a color nobody told the plugin about stays as it is painted:
  the page of a program that brings its own, the status line of neovim, the bar of a pager
  or a multiplexer. So does a gray area taller than one line, it can be part of a
  picture. In front of such a ground there is no telling what is type, so none of it is
  made clear.
- Block characters in a color of the palette are glass from the height of a line on, and
  type below that: a histogram made of them (▁▃▅▇) changes its tone on the way up.
- The empty part of a meter (gray block characters lower than a line, one color over three
  cells or more) steps back to a quarter of the strength of type.
- Which cell stands on what is looked for once in four by four pixels (`MAP`), the drawing
  only asks the map. Do not move that search into the drawing, not even into a branch
  that is never taken: a full screen of colored cells takes three times as long then.

All of this is guessing what kitty meant. A terminal that knows can say so: with
`isola_material_v1` (`Crystal.cpp`, `crystal.frag`, protocol in `liquid-glass/`) a window hands
over a buffer that holds, for every pixel, how much type covers it, its color, and what it
stands on. The plugin draws from that, and `terminals` does not matter for such a window.
The wall behind the type is the wallpaper in its real place and its own colors, softly out of
focus and dark (pale in the light scheme); how far stands above `walled()` in `crystal.frag`.
A gray ground is the same wall one step of light further.
Isola's own terminal does it; `isola.terminal.program = "isola-terminal"` puts it behind
SUPER + Return and the AI workspace.

- It is a package of its own (`isola.terminal.package`). kitty stays installed, and its windows
  keep looking as described above.
- It reads the same files as kitty (`kitty-colors.conf`, `kitty-mode.conf`). Its own config
  and all it includes are read again as soon as one of them changes, in every open window;
  the signal (`reload_terminals` in `lib.sh`) is for kitty and does no harm. It also
  understands the remote control of kitty, so `ai-send.sh` and `ai-chats.sh` work with
  windows of either kind.
- It asks before a window closes in which something runs, a second SUPER + SHIFT + Q is a
  yes. Chats in the AI workspace close at once, they can be taken up again (`ai-panel.sh`).
- `xdg-terminal-exec` and uwsm start it for programs that need a terminal
  (`xdg.terminal-exec`), kitty when it is missing.
- Without the plugin, or in a look without milk, the plugin says that it does not draw. The
  terminal then paints an ordinary translucent window.

#### Scenes

The shell has no panes: its letters, digits, signs,
threads and pictures are the glass, and room takes the place of cards and pills.
(Designs keep their panes, see `surface_apply` in `surfaces.lua`.) **Nothing lies
behind them, no plate and no patch of fog either**, and there are no islands: a
click in the bar opens a scene as large as the desk (`shell/scenes/`).

- **What was clicked becomes the scene.** The clock, the cover or the gear
  leaves its place in the bar, grows on the way and lands as the main figure
  (`liquid/Flight.qml`); closing takes it back. Everything else rises in the
  order the light from there reaches it (`liquid/Rise.qml`), and waits for the
  main figure to pass. From one scene to the next the desk stays out of focus.
- **The desk steps back.** Everything behind a scene goes out of focus until only
  its light is left, calmed towards its own mean (`liquid/Focus.qml`).
- **The glass is the lens.** Only in it the desk is still a picture. A small
  stroke is a single soft dome; whatever is as large as a word holds the whole
  picture, seen smaller than it is and centered on its light.
- **Nothing is painted on.** No highlight, window or stripe: what light lies on
  an edge comes from the brightest place of the wallpaper and has its color. Red
  and blue part by a breath, and only in large figures.
- **The glass answers to its place**: bright on a dark part of the desk, dark on
  a bright one, decided over the width of a word, never for a single letter.
- What appears is clear glass first and takes its color then; it never fades
  like paper. What the pointer is on comes closer, and a press sends a ring of
  light through the glass.

Before a box goes into the glass look, question the element that seems to need it.

- `matter.frag` and `field.frag` draw that. What the shell paints becomes a
  body: `field.frag` relaxes the drawing into a height field, like a drop held at
  its outline, and `matter.frag` refracts the desktop through its surface.
  How stout the glass around a pixel is decides how it is lit, so that a letter
  is one body and its corners and joints are not. **The alpha a thing is drawn with says
  what it is made of** (`Theme.qml`):

  | Alpha | | |
  |---|---|---|
  | up to 0.06 | light: its color glows on the desk | `Theme.fog()` |
  | 0.34 | ice, milky and matt: off, waiting, secondary | `Theme.ice()`, `textDim` |
  | 0.5 | clear or colored glass: on, or simply there | `Theme.glass()`, `text`, `accent` |
  | 0.6 | an object with colors of its own, that never turns dark or bright: app icons, covers, pictures | `Theme.objectA` |
  | from 0.78 | ink, not glass. On it use `Theme.solidAccent` and the like | |

  `Theme.veil()` is the ground of a card, which glass leaves out, `Theme.trace()`
  a thin line that has to stay.
- `shell/liquid/` has the parts that move: at rest everything is cut sharp, only
  motion is liquid. `Morph` turns a text into the next one, `Wheel` is a list
  without rows, `Thread` is a slider whose bead pulls a neck, `Underline` marks
  a choice, `Vessel` fills digits up to their value.
  `Hoop` and `Mask` are circles without corners: a `Rectangle` with a large radius
  is a polygon, and glass shows it. `Cut` is the same optics for
  the lock and the login screen, where no plugin reaches (`Theme.plain`). After a
  change to a shader there: `shell/liquid/build.sh`.
- `font.py` makes the typeface, Isola Glass (`modules/glass-font.nix`): the
  letters of JetBrains Mono, and signs of its own that are as heavy as they are.
- `material.frag` is the look of the panes: body, rim, prism, light and shadow in one pass.
  Tones are pressed together by a curve that keeps hue and order, so white
  behind dark glass becomes a deep shade of the theme instead of gray. The rim
  refracts by Snell's law, split into seven steps of the spectrum. It works in
  gamma-encoded colors and converts at both ends when Hyprland composites in
  linear light (HDR).
- `pyramid.frag` blurs: down four halvings and up again, which yields the
  blurred backdrop and the light behind it from six cheap passes.
- `Liquid.cpp` runs them all. `Liquid.hpp` lists what each hyprglass key means to
  them; the keys kept their names, so presets and live switching work as before.
- `hyprglass.patch` hooks them in behind the option `liquid`, and adds
  `drawn_region`. Qt reports the whole surface as changed with every frame and
  the shell is one surface as large as the screen, so every tick of the
  equalizer used to redraw everything. `Bar.qml` now names the parts it draws in
  as its blur region, and damage, sampling and shape tracing stay inside. **What
  the bar's window draws outside the strip and the open islands does not show
  up** under glass and blur. Windows also no longer blur again for changes in
  layers above them.

Glass costs only when something is drawn, and Qt commits the whole window for every
tick of any animation, seen or not. **So nothing may run that nobody sees**, and what
moves slowly in glass (equalizer, cursor, the thread of a song) steps with a `Timer`
instead of gliding. `hyprctl -j hyprglass stats` counts frames; with
`debug = { timers = true }` it times the passes. At rest the bar draws none.

The build checks the shaders with glslang: one that the driver rejects would only
show as a notice and the classic glass.

Milk reads what a control is from the color the shell paints, and a fade passes through
mixtures of two such codes. One that means something else is a flash of a few frames.
`nix build .#checks.x86_64-linux.milk-fades -L` runs the fades between the states of a
control through `milk.frag`, without a graphics card. New codes in `Theme.qml` belong in there too.

A new hyprglass release: bump the version in `modules/hyprglass.nix`; if the
patch no longer applies, redo it on the new sources.

## Motion

One motion language for compositor and shell, modelled on Apple's:
whatever moves is a spring, whatever only fades uses an ease-out. Springs
are specified like Apple's (response in seconds, damping fraction) and
tuned to feel instant: islands, windows and controls cover 90 % of
their way in about 100ms. Fullscreen modals and workspace slides take a
calmer pace (about 150ms to 90 %), and their fades 110-180ms.

| Spring | Response / damping | Used for |
| --- | --- | --- |
| pop | 0.22 / 0.85 | opening windows (about 1 % overshoot) |
| snappy | 0.18 / 0.92 | re-tiling and moving windows, the workspace capsule, sliders |
| glide | 0.24 / 1.00 | workspace slides (compositor only) |
| smooth | 0.16 / 1.00 | islands opening and collapsing, no overshoot (shell only) |
| press | 0.14 / 0.75 | hover and press feedback (shell only) |
| sheet | 0.24 / 1.00 | fullscreen modals: sheets, wallpaper picker, power confirm, no overshoot (shell only) |

Every button shows its bounds at rest (a quiet capsule, disc or card; only
the power row in quick settings waits for the pointer), and
hovering lights it up: a soft accent light under the pointer that trails it.
A press makes it flare, letting go puts it out until the pointer moves on
(`HoverSense.qml`).
`HoverGlow.qml` is for pills and flat surfaces (white on accent fills),
`HoverCard.qml` for tall cards. In the bar the light covers what a click would
hit, not the whole pill: every target is a `bar/Hotspot.qml`, which takes the
click and gives the light its shape, and the light springs from one to the
next. It ends in a straight line where the pill goes on, past
which it runs out over a few pixels (`EdgeSpill.qml`), and in the pill's own
round cap where the pill ends; the accent fields (song controls, the
health pill's button) are cut the same way. The active workspace stays a whole
capsule, and the light beside it fills the corners up to its round side. List rows, app icons and
calendar days have no surface at rest; there `HoverField.qml` fades in a
bounded field with the same light. On the volume and microphone sliders and
the song's position the light goes out while they are dragged, and the right edge of the fill glows
instead (`EdgeGlow.qml`).

The cards of the quick settings are `Theme.card` (sliders `Theme.cardTrack`),
a deeper shade of the accent laid on thinly, so they carry the hue of the
theme instead of turning gray.

The shell has six designs: pills (shown as *Isola*), tiles, glyphs, village, galaxy and circus,
and in glass *Scenes* as well
(`bar-style.sh`, Quick Settings › Appearance › Design, `Theme.barStyle`). A design covers the bar, the
islands and the sheets. Pills are the shell itself; every other design is experimental, says so in the settings, and is a
folder with a `Look.qml` that `services/Looks.qml` loads:

| Property | |
|---|---|
| `label`, `preview` | name and picture in the settings; the picture is told `on` |
| `spaces`, `tools`, `health`, `load`, `system`, `center` | the groups of the bar, each a `Component`. A `Slot` in `Bar.qml` shows it in place of the pill; it answers to the same names (`pillRect`, `pillHome`) |
| `spacing`, `inset`, `collapsed` | gaps in the strip, where islands start below its top, the radius an island grows from |
| `panel` | the ground of an island or a sheet. Gets `sign` (what it shows: `calendar`, `weather` …), `open`, `sheet`, `full` (its final size) and `radius` (`Backing.qml`) |
| `ground` | a surface of its own behind the bar, if it needs one |
| `skin` | overrides for `Theme`: any color, `font`, `headFont` (titles), `eyebrowFont` (small labels), `islandRadius`, `corner` (the largest radius of a card), `pill`, `ground` (what lists fade into) |
| `skin.shade`, `skin.trim` | how a surface in an island is filled, `(color, plate) => [top, bottom]`, and what is drawn on it. All cards, buttons and tracks are a `Plate.qml` |
| `skin.tile` | how `tiles/Tile.qml` is dressed in a design of your own: `radius`, `margin`, `font`, `hue`, `dark` (stays dark in the light theme), and the components `back`, `front` (below and above the scene), `disc` (the record of the song), `box` (the parcel of the updates). They get the `tile` |
| `skin.beam` | a component behind a group of tiles |
| `skin.glyphic` | `true`: cards and buttons carry their icon large and cut by the edge instead of small beside the text. They pass it on as `Plate.emblem` (`emblemAt`, `emblemLit`), the trim draws it |
| `stage` | a `stage/Scene.qml` with what the design acts out on the desk |
| `night` | `true` keeps the shell dark in the light theme |
| `experimental` | `false` takes away the tag *Experimental* below its name; without it every design has one, your own too |

What a design leaves out stays as in the pills. Designs of your own go to
`~/.config/isola/looks/<name>/Look.qml` and show up in the settings after a
restart of the shell. They can use its parts: `import qs.theme`, `qs.services`,
`qs.tiles`. An error in one is logged (`Look <name>: …`) and the pills stay.

A tile is a drawing of what it stands for,
with the value printed on it: an open parcel for updates, a fan for the GPU, a
record in its sleeve for the song. All of them share a few parts:

- `Tones.js` makes one ladder of shades out of one color, in OKLCH, so every
  hue has the same steps of lightness (yellow bends to amber in the dark).
  Light and dark themes have a ladder each.
- `Tile.qml` is the window onto the drawing: light from above, a hairline rim,
  a soft shadow, a reflection that follows the pointer. `Layer.qml` shifts
  parts of the drawing by their depth, `Vec.qml` is one piece of it (an SVG
  path with a gradient or a stroke), `Num.qml` the number with rolling digits.
- Nothing moves at rest, except the record of a song that plays, the gears
  while the system works and the parcel while it updates. The pointer wakes a
  tile (`live`, 0 to 1).
- Clock and weather show the real sky: `Sun.js` works out where the sun or the
  moon stands from the date and `isola.weather`.
- `TilePanel.qml` is the ground of an island: the material of a tile, and its
  drawing large in the upper corner (`Tile.bare`: the scene without the frame).
  `TileTrim.qml` puts the light on the surfaces: buttons stand out, tracks and
  text fields are carved in.
- An island grows out of the tile that was clicked and takes the place of the
  whole group (`IslandPanel.anchorRect`). On a screen too narrow for all tiles
  the song gets shorter, then the strip smaller.

Glyphs set the icon large behind the value instead of small beside it.

- `Glyphs.js` holds the drawings, plain geometry on a field of 60 by 60. A
  sign that measures something is its own gauge: it is filled as far as the
  value goes.
- `Glyph.qml` shows one, denser at the top and gone towards the foot, where the
  figure stands (`Figure.qml`). Under the pointer a light runs over it.
  `Sign.qml` is a place in the bar.
- `Veil.qml` is a surface of its own below the windows: a shade from the top
  edge that keeps the signs legible on any picture, and one shine that glides to
  the sign under the pointer (`services/BarLight.qml`).
- `GlyphPanel.qml` is the ground of an island, its glyph large behind the
  content, `GlyphTrim.qml` draws the emblems of the cards.
- `font.py` makes Isola Grotesk: Geist with figures of one width.

Village, galaxy and circus dress `tiles/Tile.qml` and bring drawings, fonts and
panels of their own. `Mat.js` holds the materials of each. They also have a
stage:

- `modules/Stage.qml` is a window over everything that takes no input and is only
  there while something plays. Hyprland's events say when a window opens or
  closes and when the workspace changes; a notification, a finished update and a
  timer of a few minutes are the other cues. Behind a fullscreen window nothing
  plays.
- `stage/Scene.qml` is what a design fills in: `opened(rect, app)`,
  `closed(rect)`, `switched(way)`, `noticed()`, `passed()`, `finished()`. Each
  plays an `Act.qml`, a drawing that is a function of its time `t` (0 to 1).
- A window that opens is on the screen at once and can be used. The act lays
  pieces of the wallpaper over it (`Wall.qml`) and takes them away again.
- `qs ipc call stage finished` (or `opened 200 200 900 600` …) plays one for a
  look. *Effects* next to the designs turns all of it off
  (`toggle-effects.sh`, `Theme.effects`).

When an island opens, its content stands still on the screen while the box
uncovers it, and the parts rise into place one after the other within about
0.3 s (`Cascade.qml`, `cascade: <layout>` on the `IslandPanel`). One choice out
of a few is a `SegmentedPill.qml`, whose capsule glides (`tall`: logo above
label, as for the assistant in the settings); tiles are for what goes on and
off by itself. A choice shown as pictures has the chosen name in a filled
capsule (`LookTile.qml`). Calendar, weather and
media share one width (`Theme.islandWide`), so they look the same whether the
center pill is short or carries a song. Scrolling areas of the sheets dissolve
at the lower edge (`EdgeFade.qml`).

- Hyprland runs real spring physics (`hl.curve` with `type =
  "spring"`): a window re-tiled mid-flight keeps its velocity. Springs
  ignore an animation's `speed`, but the field is still required.
- QML can't run Hyprland's physics, so `scripts/spring-curve.py`
  samples a spring into an `Easing.BezierSpline` (error below 1 %) with
  its settle time as duration. The results live in `Theme.springs`;
  modules use them through `Spring { kind: "pop" }` in place of a
  `NumberAnimation`.
- The workspace pills show the active workspace as one accent capsule
  that glides between segments, with the labels inverting exactly where
  it covers them. The pills follow Hyprland's `workspacev2` event
  directly, because `Hyprland.focusedWorkspace` updates about 200 ms late.
- Screenshot and colour-picker overlays (`selection`, `hyprpicker`) have
  no layer animation, so a fading overlay never lands in a screenshot.

## Parts and shortcuts

- `Super+L` — lock screen, Quickshell's own (`shell/lock.qml`,
  look in `modules/lock/`): the wallpaper with the date as an eyebrow and a
  thin clock in the middle, digits rolling on each minute. Any key or mouse
  move eases a password pill in below the clock (the clock glides up, the
  wallpaper frosts like macOS). The pill is as bare as it gets - no text,
  caret or button, only dots that fade and grow in per character while
  the row re-centers in one glide; Enter submits, Caps Lock shows as a
  glyph, a wrong password shakes it. Its material is the surface look of
  the bar's pills (light/dark base; blur frosted, solid/flat opaque), drawn from the
  wallpaper by the pill itself since hyprglass doesn't reach lock
  surfaces. In glass there is no pill: a clock as large as the screen can take
  is the lens of the wallpaper, the date and the dots are glass as well
  (`shell/liquid/Cut.qml`). Locking crossfades in over the desktop, unlocking fades out
  with a slight zoom (`misc.session_lock_xray`). Calm ease-outs, nothing
  overshoots.
  - Runs as its own Quickshell instance with file watching off, so editing
    or restarting the shell never touches an active lock. Passwords go
    through PAM (hyprlock's service).
  - `lock-screen.sh` starts it for the keybinds, the power menu and
    hypridle, and falls back to hyprlock if it does not hold the lock
    within 4 s or ends without unlocking (crash, killed); hyprlock then
    takes over the dead lock (`misc.allow_session_lock_restore`). Handshake
    via `$XDG_RUNTIME_DIR/qs-lock.state`.
  - Design work without locking: `qs -p ~/.config/quickshell/lock-preview.qml`
    (Enter with "wrong" fails, anything else closes; IPC target
    `lockpreview`, `surface <look>` / `light <bool>` try the looks),
    screenshots work there.
- `Ctrl+Shift+Esc` / `Super+Ctrl+T` — Activity, a system monitor modal in
  three columns: the vitals (CPU, memory, GPU, disk, network, each with a
  two-minute sparkline) as a rail on the left, the selected one joined to
  its detail panel in the middle (big number, a large flowing chart, then
  the cores as level bars grouped by core complex, memory and VRAM as
  composition bars, the volumes, and a strip of figures), the sortable and
  searchable process table with End on the right. Each process shows its
  share of every vital, and selecting a vital sorts by it. GPU (DRM fdinfo),
  disk (`/proc/<pid>/io`) and network (the kernel's TCP counters) are only
  readable for the user's own processes; others show a dash. The kernel has
  no such counter for UDP (calls, games, QUIC), so a small BPF program adds
  it up while the modal is open (`modules/udp-counter.nix`, socket-activated,
  not root). Fed by `sysmon.py` from
  /proc and /sys, which runs for the whole session in a cheap lite mode
  (~0.2 % of one core, no process table), so the charts are already full
  when the modal opens; opening it switches the feed to full mode.
  `qs ipc call activity vital <cpu|mem|gpu|disk|net>` switches the page
  (for screenshots).
- Speed test (quick settings, Internet page, or `qs ipc call speedtest
  toggle`) — a sheet with a card per direction: the ring with the live
  number and the run as a line, both on one scale. 12 s down, 12 s up
  against fast.com (`network-speedtest.sh`); at rest the cards show the best
  second and the average.
- `Super+K` — keyboard shortcut sheet (fullscreen modal, searchable; also the
  keyboard icon in the tools pill), as a keyboard in the layout of the real device
  or as a list. It is generated
  from the `section()`/`bind()` lines in `config/hypr/hyprland.lua` by
  `keybindings-list.py`; every bind carries its sheet label.
- `Super+Space` — app launcher (Dynamic Island, also `ai <question>`). Nothing is
  marked until somebody types, presses an arrow key or points at an app, and the
  pointer's mark goes out when it leaves the island
- `Super+A` (`isola.ai.enable`) — new AI session in its own window on the AI workspace,
  `Super+Shift+A` the same starting in the list of past sessions to resume
  (OpenCode: the last one). Provider-agnostic:
  Claude (claude-code), ChatGPT (codex), Gemini (antigravity-cli) or
  OpenRouter via the open-source OpenCode harness. `ai-provider.sh` has the
  commands of each. Switch the provider in the quick settings or on the AI
  tab of the System sheet, which also shows (`ai-status.py`) who is signed
  in, the model, and what the security scan asked Claude;
  `ai <question>` in the launcher prompts the active one. The AI pill in the
  bar only jumps to the workspace and back.
- Apps with a workspace of their own (`isola.apps`, `app-workspace.sh`; by
  default the browser on `Super+B`): jump there and start the app if needed,
  press again to go back. Their windows always land there (window rule), also
  from the launcher or a link opened elsewhere. The AI panel has workspace 11.
- Web apps (`isola.webApps`, `modules/web-apps.nix`) are Chrome windows
  without tabs and address bar, each with a launcher entry
  `webapp-<name>.desktop` and, if set, a shortcut. Chrome derives the window
  class from the address (`chrome-<host>_<path>-Default`), and so does the
  module. An entry of the same name in `isola.apps` gives one a workspace.
- Chrome (`isola.chrome.enable`) follows the wallpaper palette live through
  its managed policy file (`BrowserThemeColor`, written by `theme-gtk.sh`). It
  stays solid, because a compositor opacity rule would fade the text too.
- Zen Browser (`isola.zen.enable`) is as translucent as the terminals, in the
  palette of the wallpaper (`config/zen/userChrome.css`). It reads its colors
  only at start, so `theme-zen.sh` restarts a running Zen after a change of
  the palette; its windows come back on their workspaces.
- Apps the theme does not cover: every executable in `~/.config/isola/theme.d`
  runs after a change of the palette, with `BG`, `SURFACE`, `TEXT`, `DIM`,
  `ACC`, `ONACC` (RRGGBB), `GLASS`, `TRANSLUCENT` (1 under glass and blur) and
  `MODE` (dark or light) in its environment.
- The system pill's link icon is green online, orange when linked without
  a route to the internet (NetworkManager's view, nothing is pinged) and red
  offline; Bluetooth (shown while powered) is green with a
  device connected, otherwise in the accent.
- While the quick settings are open, the load pill, the health pill and the
  caffeine button leave the bar: the island shows all of it.
- Load pill (between the tools and the health pill): CPU, memory and GPU, green
  to red by how busy they are; a click opens the Activity sheet on the value
  under the pointer. Its GPU figure is busy time weighted by the current clock
  (busy alone reads 60% for a desktop repaint at the lowest DPM step);
  `amdgpu_top` shows the full picture per engine and process.
- Health pill (between the load and the system pill), without a word: a
  plain green package when the system is up to date, otherwise with the
  number of updates (a hammer for security fixes) that wait, or a restart arrow once one is installed; then the
  shield with the security score, and with the score to expect after the
  restart ("87 -> 90"). Colored from green to red (`Theme.level`), like CPU,
  RAM and GPU in the load pill: updates turn orange after a week without
  one (or with 200 waiting) and red after a month. There is one
  button (`PillAction.qml`: icon and number, under the pointer in an accent
  field as tall as the pill), for the process under way: pause, continue, and
  restart at the end; without one it starts the updates that wait. Starting
  over and scanning alone are only in the System sheet, which a click beside
  the button opens, on the score its Security tab. While something runs, an icon and a word slide in before
  that state and say what it is at (Update, Scan, Fixes, the package being
  built, Password; `WorkSeg.qml`), and the pill itself fills with the
  progress (`ProgressFill.qml`, gradients in the pill's own outline: a clear
  front edge, and a light that runs up to it while work goes on). A paused run
  keeps its fill, at rest and in orange. The SYSTEM row in the quick settings
  fills the same way, for the same work (`fill*`, `activity` and `brief` in
  `SoftwareUpdate.qml`).
  Seven dots, one per step of the process, stay from its start until the
  restart, also while it is paused.
  That covers work from anywhere: scans, searches and fix builds report to
  `~/.local/state/quickshell/jobs.json` (`scripts/jobs.py`), also when they
  were started in a terminal. The System sheet lists them under its header.
- Weekly maintenance (`Maintenance.qml`): when the PC starts or wakes up and
  the last update is more than a week old, it runs right away, and looks for
  vulnerabilities on the way. An audit runs on its own when the running
  system is another one (restart after an update, `nixos-rebuild switch`), so
  the score is the new system's, or when the last one is over a day old (a PC
  that never sleeps looks every hour). It waits for the
  network and for the session to be unlocked, because the update still asks
  for the password (a password-less start would let anything that can write
  `/etc/nixos` become root). A dismissed or failed update is not retried for
  12 hours.
- When an open island on the right needs the room, the center pill gives way
  to the left together with the pills it pushes, and returns afterwards.
- Media (in the center pill, `MediaSeg.qml`; `isola.player` picks the player):
  while a player is open with a song, playing or paused, the pill shows the cover inside a progress ring,
  title, artist and a small equalizer; a new track rolls in, a pause dims the
  cover. Under the pointer previous, play and next take the equalizer's place
  as the end of the pill (`Transport.qml`): one accent field as tall as the
  pill glides between them. A click on the rest opens the media island, where
  the position in the song is a round bar to drag (`SeekBar.qml`). The app
  itself opens on its own workspace without taking the focus there.
- With Spotify the media island has a lower half (`media/Browse.qml`), opened
  with the button next to the player's name or by typing: the liked
  songs as an accent card (`LikedCard.qml`), the user's playlists, and a search
  through all songs. Enter or a click plays, handed to
  the app over MPRIS (`OpenUri`). The lists come from Spotify's Web API
  (`spotify.py`), which needs a client ID once: the island asks for it and
  shows the steps, then signs in through the browser. An own client ID needs
  Premium; the sign-in lasts 180 days. Client ID and tokens are in
  `~/.local/state/isola/spotify.json`, readable by the user only.
- Bell (in the center pill, between the weather and the media, `Super+N`) — the
  notification center island: one stack per app (fan out with a click,
  dismiss with the corner button), a click on a card runs its default
  action. The bell shows the count, glows in the accent for anything
  unseen and swings once per new notification; Do not disturb
  (`Super+Ctrl+,`, persisted in `notifications-dnd`) keeps it quiet. There
  are no popups.
- System pill (link, Bluetooth, gear) — quick settings island. The link opens
  it on the internet page, Bluetooth on its page, the gear (its outline
  lights up under the pointer) on the main page, a control center: CPU, memory and GPU as rings (a click opens the Activity sheet on
  that value), then Internet and Bluetooth, tiles for night
  light, caffeine, do not disturb and the theme, volume and microphone, the
  SYSTEM row, the AI provider, the current look, and a footer with the Google
  account and the power actions. Whatever needs more room is a detail page
  that slides in over the main one while the island springs to its height
  (`qs ipc call quicksettings page net|bt|sound|look`); Escape or Backspace
  goes back. The accent only marks what is on.
  The Appearance page holds the look-and-feel settings (all persisted in
  `~/.local/state/quickshell/` and re-applied on login):
  - **Surface** — four looks for terminals, translucent apps and the
    shell (`surface-set.sh`, values in `config/hypr/surfaces.lua`).
    Under glass and blur, translucent windows (kitty, GTK) sit on the
    pure base like the shell, black in dark and white in light (`scheme_base`
    in `lib.sh`), so a black wallpaper stays black behind them; the theme
    color comes in through the hyprglass tint:
    - *Glass*: liquid glass, drawn by our own optics (`liquid-glass/`,
      see "The glass" above). Windows: a calm body that keeps the hues behind
      it, a thick rounded rim that bends them and splits them into a spectrum,
      one lamp from the top left, a soft shadow. It turns milky where other
      windows stack behind. The shell is milk glass with clear type, or in
      *Scenes* has no panes at all.
    - *Blur*: frosted material in the spirit of Apple's: a deep, even
      blur with the backdrop saturated (colors instead of gray mush), a
      fine grain against banding and rainbow fringes along the
      edges (chromatic aberration 4.5 on refraction 0.6, in an edge zone
      of 8 % of the surface, so the bar pills only get a hairline); no
      light - no edge glow, specular shine or lens dome. The shell uses
      the same values as the windows (`layers.preset = "default"`).
    - *Solid*: opaque, 4px accent frame on the active window and open
      islands.
    - *Flat*: opaque and frameless; inactive windows dim slightly instead.
  - **Design** — of bar, islands and sheets: pills, tiles, glyphs, village,
    galaxy, circus or one of your own (`bar-style.sh`). *Effects* switches what
    the last three act out on the desk (`toggle-effects.sh`)
  - **Contrast** — for solid and flat: pure black/white surfaces vs. the
    wallpaper color (`toggle-contrast.sh`)
  - **Dark / light** — regenerates the matugen palette for the other
    scheme and flips GTK, hyprglass and the shell (`toggle-theme.sh`)
  - **CRT filter** — `toggle-crt.sh`: a CRT pass over the whole screen on
    top of whatever theme and surface are picked, keeping their colors
    (after vdawg-git/space_dots "Golden Era"). `config/hypr/crt.frag`
    runs as Hyprland's screen shader: thresholded phosphor glow that only
    spills into dark surroundings (bright pages stay readable), scanlines,
    aperture grille, grain, vignette, rounded tube corners; its `AMBER`
    constants bring back the amber phosphor of the original. It has no
    barrel distortion (the hardware cursor would drift) and no `time`
    uniform: animated grain needs `debug:damage_tracking = 0`, a full
    redraw on every refresh. With tracking 1 any change redraws the whole
    monitor, so the glow stays correct, and nothing is drawn while idle.
    `crt_apply()` in `surfaces.lua` switches shader and tracking (start,
    reload, every surface apply). Screenshots and screen sharing never
    show the shader pass (Hyprland blocks it for screencopy).
  - **Display scale** — GNOME-style whole-desktop scaling via the monitor
    scale (`display-scale.sh`)
  - **HDR** — chip in the display header (`toggle-hdr.sh`): `cm =
    "hdredid"` (tone mapped to what the monitor reports) with 10-bit output. Hyprland's defaults for SDR content inside HDR looked off (white
    at 80 nits, black lifted to 0.2 nits, piecewise sRGB decoding), so HDR
    sets `sdr_eotf = "gamma22"`, `sdr_min_luminance = 0.005`,
    `sdr_max_luminance = 250`. Off names srgb / 8 bit and the SDR defaults
    explicitly (fields a rule leaves out keep their last value). Scale and
    HDR share the one monitor rule, `display_apply()` in
    `config/hypr/session.lua`. The scripts call it live, and
    `hyprland.lua` on every load: a rebuild that changes the config makes
    Hyprland reload it, and scale, HDR and colors stay as they were.
    Fullscreen HDR apps switch on their own either way
    (`render:cm_auto_hdr`)
  - **Corners** — chip in the display header (`toggle-corners.sh`): rounded
    screen corners like a laptop or phone display, drawn by the shell
    (`ScreenCorners.qml`) as four tiny click-through overlay surfaces per
    screen - no screen shader, no per-frame cost. Radius 40, concentric
    with the windows (rounding 24 + outer gap 16); they spring in and out
    and stay above fullscreen apps
  - **Night light** — `hyprsunset` at 4000K (`Super+Ctrl+N`)
  - **Caffeine** — pauses the idle lock (`Super+Ctrl+I`). To keep only the
    sleep away while something runs, hold an inhibitor: `systemd-inhibit
    --what=sleep <cmd>`. Screen and lock go on as usual, and the PC sleeps
    once it is let go, if nobody is there
- Screenshots: `Print` (region), `Shift+Print` (screen), `Super+Shift+S`;
  screen recording toggle: `Super+R` / `Alt+Print`; the capture island in
  the bar offers full/region and compressed/lossless for both. All of it
  runs through `capture.sh`. A screenshot is
  the screen at the moment of the key: it is taken first, hyprpicker holds the picture
  still, and the region is cut out of it. So hovers and menus can be captured.
- System (health pill, SYSTEM row in the quick settings; `SoftwareUpdate.qml`):
  updates and security in one sheet. The ring shows a check mark when the
  system is up to date, otherwise how many packages and flatpak apps an
  update would bring, or how many vulnerable packages can be fixed here
  (amber when the last update is over a week ago, red after 30 days); below
  it the security score. On the right four tabs: Updates (old -> new),
  Security (every vulnerable package with the way it gets fixed, then the
  audit's other findings, `SecurityPanel.qml`), Programs, and all packages
  including libraries, with a search over all of it.
  `system-update.py check` looks for updates every three hours: it resolves
  the flake inputs into a scratch lock file and compares a dry run of the
  system with the installed closure, so inputs that moved without a new
  package version do not count.
- One run does everything (the round button, `system-update.py run` as the
  transient user unit `system-update`):
  1. `nix flake update`, then build the system as nixpkgs has it
  2. scan that build for CVEs (`security-audit.py cves`)
  3. look for fixes of what is left, trial-build them and build the system
     with them (`security-fixes.py`, below)
  4. ask for the password (polkit) and start `system-update.service` (root,
     `modules/system-update.nix`): it evaluates as the owner of `/etc/nixos` (libgit2
     rejects a foreign-owned repo for root; sudo only passes via `SUDO_UID`),
     installs with `nix-env --set` + `switch-to-configuration boot` (never a
     live switch, see below) and runs `flatpak update`
  5. commit and push `flake.lock`, `security-fixes.json` and `patches/`
  Steps 2 and 3 never stand in the way: a scan that fails, a fix that does
  not build or a system that does not build with them means an update without
  them. A notification says what changed and the button becomes **Restart**.
  A failed or cancelled install restores all of these files.
  The sheet and the health pill show the position in the whole process
  (seven steps up to the restart) and how many of how many packages are
  built. What is finished is kept for a day (`Progress`, with garbage
  collection roots): after a dismissed password, a shutdown or a crash the
  sheet says "Update paused" at that step, and **Continue** goes on from there
  instead of starting over. **Pause** (pill, quick settings, sheet) works until
  the password is given; a run paused by hand waits for the hand. **Start
  over** in the sheet begins again with step 1 (`system-update.py start
  --fresh`). While a system waits for a restart, `system-update.py preview`
  tells what it brings compared with the booted one, also after a rebuild by
  hand: packages, fixed vulnerabilities, score before and after. The sheet,
  the reboot confirmation and the pill show it. A run that was cut off goes on by itself with the
  next start or wake; a dismissed password waits for the click. While a run is
  on, the gear of the system pill keeps turning (`SystemState.systemBusy`)
  and the sheet shows its steps and live log. It asks for the password right
  below the ring; a run started in the background gets the small prompt sheet
  instead (see below). `qs ipc call update toggle|start` works from a script.
- Security fixes ahead of nixpkgs (`security-fixes.py`): for every CVE that is known to be exploited or of
  high or critical severity (CVSS >= 7.0) that the new system still has, and
  that the AI review did not clear, in this order:
  1. a newer release of the same series, or a patch, in nixpkgs staging or
     master
  2. the fix commits OSV names, or commits that name the CVE, in the
     project's official repository (`REPOS`, or where the package's source
     comes from); if a commit does not apply, its copy on a release branch
  3. only when that yields nothing, Claude Haiku looks for the commit. It
     returns a reference and nothing else: the commit has to exist in the
     official repository, and a second question has to confirm that the patch
     fixes what the CVE describes
  Programs that nixpkgs unpacks from the vendor's own build (Chrome, VS Code)
  are not built but downloaded: the version nixpkgs staging or master has, or
  else the vendor's newest release from the address nixpkgs uses (Chrome's
  version API, GitHub releases), with a pinned hash and a check that it
  starts. Libraries are never taken as binaries. To be replaceable, such a
  program has to be installed as `pkgs.<name>`; overrides go into an overlay.
  Every fix is built once before the update relies on it (at most 30 minutes
  per package) and must still offer the library names, symbols and programs
  the installed one has, because the rest of the system is not rebuilt. If a
  newer release fails that, patches for the installed version get a try.
  If the installed release turns out to contain the fix already (CVE entries
  often name one version too many), the CVE is noted as a false alarm and
  leaves the audit. Kernel, compilers, browsers built from source and other huge packages are
  never built here, only reported. `security-fixes.py routes` prints how each package gets
  fixed. A grafted package keeps its store name (replacing needs equal path
  lengths), so `nix` and vulnix show the old version; the real one is in
  `/etc/security-fixes.json` and in the sheet.
  Off switch: `security.builtFixes.enable = false`.
- Password prompts (`modules/auth/AuthPrompt.qml`): Quickshell is the
  session's polkit agent, so everything that needs root asks in the shell's
  own look, with the lock screen's password pill. Only one agent can serve a
  session (`qs log | grep "polkit agent"` tells whether the shell has the
  place); in a terminal `sudo` and `pkttyagent` work without it.
- Security audit (Security tab of the System sheet; the round button on the
  score runs one without an update or a password). Long lists have a scroll
  pill in the right margin (`ScrollPill.qml`: faint at rest, stronger while
  scrolling, draggable, a click beside it pages). The score is 100 minus 12 per issue, 4 per warning, and for
  the CVE scan 3 per critical and 1 per high package (capped at 30), plus 15
  per package with a CVE that attackers are known to use. `security-audit.py` runs unprivileged checks (Secure
  Boot, disk encryption, firewall and exposed ports (listeners that the
  firewall also lets in, read from the evaluated config), SSH, Bluetooth,
  password-less root paths, Nix daemon settings, key and config modes,
  stray secrets, world-writable files, idle lock, update age, flatpak
  sandboxes) plus a CVE scan of everything installed through Nix (vulnix
  over the runtime closures of the system, home-manager and nix-env
  profiles - build-time-only inputs are left out), scores the result
  and keeps the last five audits in `~/.local/state/quickshell/audits/`.
  vulnix matches on name and version only, so a fix nixpkgs backports as
  a patch (glibc gets its whole release branch that way) still shows up.
  The audit therefore reads each finding's patch inputs and looks for the
  flagged CVE ids in their file names and contents (avahi ships
  `CVE-2025-68468.patch`): a CVE named in a patch is listed as "patched in
  nixpkgs" and not scored. Packages from the binary cache are registered
  with Hydra's deriver, whose `.drv` never exists locally, so the audit
  instantiates the system configuration and takes the derivation of the
  same name from its closure; patch files that were never downloaded are
  substituted. `config/vulnix-whitelist.toml` covers fixes and name
  collisions by hand (each entry says why).
  What is left goes through an AI review: Claude Haiku via the `claude`
  CLI (the Claude subscription, no API key), run locked down (`--safe-mode
  --restricted --strict-mcp-config`, only WebSearch/WebFetch, nothing
  persisted). Per package it gets the CVE descriptions, the nixpkgs patches
  with their headers, the build flags (configure/meson/cmake: is the
  optional part a CVE is about built at all), the architectures the
  installed copies are built for (ELF headers: Steam's runtime adds 32-bit
  copies, so "32-bit only" is not dismissed blindly) and the other
  installed versions of the name (`dbus-1` is a config directory, not
  dbus 1), and returns affected / fixed / not applicable / unclear per
  CVE with a reason. Only fixed or not applicable with high confidence
  clears a CVE from the score ("Fixed or not affected" in the sheet); every
  other verdict stays listed. Verdicts are cached in
  `~/.local/state/quickshell/audit-ai.json` per package version, patch set
  and architectures (unclear ones for 3 days, the rest for 30), so a run
  only asks about what is new; the first full review takes about a minute
  and a half. `security-audit.py run --no-ai` skips it.
  `qs ipc call audit toggle|run|start` works from a script.
  - How pressing a CVE is (`scripts/threats.py`): CVSS says what a hole could
    do, not whether anybody uses it. Two public lists say that, both
    downloaded whole once a day, so nobody learns what is installed: CISA's
    known exploited vulnerabilities, and EPSS (how likely a CVE is to be
    exploited within 30 days). One from CISA's list counts whatever its
    score, raises a notification the first time it is seen, turns the shield
    on the bar red, and is looked for by the fix search. The AI's word alone
    does not clear it, nor does a patch only the AI vouches for: the fixed
    release in its OSV record has to confirm it. Everything is sorted by this.
  - The kernel is not in vulnix's database. Its developers file their own
    CVEs, and OSV is asked with the running version (the one thing that is
    sent). They hardly ever come with a CVSS score, so a kernel with open ones costs
    one point, like a package of high severity.
  - Packages with another name in the CVE database (`expat` is `libexpat`
    there) are listed in `CPE` in `security-audit.py`. Zen and other browsers
    built on Firefox are looked up by the version of their engine
    (`platform.ini`).
  - "Not covered" lists what the scan cannot see: programs that bring a
    browser engine of their own, Flatpaks, and packages whose name the
    database does not know (`cve-db`, a look into vulnix's database).
  - The rules are tested: `nix build .#checks.x86_64-linux.security-audit`.
- Passwords island (`isola.chrome.enable`, `Super+Shift+P`, key in the bar's
  tools pill): the
  Google passwords, read from Chrome's local synced copy by
  `passwords.py` (keyring secret via `secret-tool`, read-only). Enter
  copies the password for 30 s - the clipboard history watcher is paused
  meanwhile and the clipboard wiped afterwards; Shift+Enter copies the
  account, Tab reveals (mouse: left / right / middle click). Editing
  stays in Chrome / passwords.google.com.
- Icons: Papirus, `Papirus-Dark` on the dark scheme and `Papirus-Light` on
  the light one (`theme-gtk.sh` writes `gtk-3.0/gtk-4.0/settings.ini` and
  the gsettings key); the launcher uses `Papirus-Dark` via a Quickshell
  pragma in `shell.qml`.
- Known-good pin: 15 minutes after a boot, a generation that was booted,
  reached the desktop and has no failed units is recorded in the
  `known-good` system profile (last three kept). It shows up in the boot
  menu as `NixOS [known-good]` and survives both the menu limit and the
  GC, so a run of bad rebuilds cannot push out the last working system.
  `systemctl start known-good` pins by hand; `journalctl -u known-good`
  says why a boot was not pinned.
- Secure Boot (`isola.secureBoot.enable`): signed boot images, with the
  known-good pin still in the menu. Setup: [`secure-boot.md`](secure-boot.md).
- Update with the button in the quick settings (above), or by hand: `nix flake update`, then `sudo nixos-rebuild boot` and reboot
  instead of `switch`: updates on the rolling channel regularly
  replace glibc or systemd, and a live switch then restarts nearly every
  unit. Config-only changes still go through `switch`.
- Changes to the user units or the uwsm environment need a re-login to fully
  apply.
