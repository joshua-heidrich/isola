-- =============================================================================
-- Hyprland configuration (Lua). Installed by modules/home.nix as
-- ~/.config/hypr/hyprland.lua, which fills in the @...@ marks from the isola.*
-- options and appends isola.hyprland.extraConfig. home-manager adds the
-- loading of the hyprglass plugin.
--
-- Runtime changes from scripts go through `hyprctl eval '<lua>'`
-- (hl.config / hl.monitor / hl.bind ...) and `hyprctl dispatch 'hl.dsp...'`;
-- `hyprctl keyword` does not exist for Lua configs.
--
-- The key bindings at the bottom feed the shortcut sheet: keybindings-list.py
-- parses the section(), bind() and bind_run() lines, so keep that shape.
-- =============================================================================

---------------------------------------------------------------- monitors ----
-- One rule for every plugged-in monitor, with the saved display scale and
-- HDR mode (session.lua). Read here and not only set
-- by a script on login: this file is loaded again after every rebuild that
-- changes it, and the display must come out of that as it was. The plain
-- rule is the fallback for a missing link. VRR via misc.vrr.
display_mode = "@monitorMode@"
local session = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/session.lua")
if session then
  display_apply()
else
  hl.monitor({ output = "", mode = display_mode, position = "auto", scale = "auto" })
end

---------------------------------------------------------- environment ----
-- Session-wide variables live in ~/.config/uwsm/env. Only what the
-- compositor's own children need beyond that: Hyprland drops TZDIR, and
-- without it GLib finds no timezone on NixOS (GNOME Calendar aborts).
hl.env("TZDIR", "/etc/zoneinfo")

-------------------------------------------------------------- autostart ----
-- Everything else is a systemd user unit (modules/home.nix) that starts with
-- graphical-session.target. `uwsm finalize` signals readiness and exports
-- the compositor's variables to systemd (Hyprland 0.56+ leaves that to the
-- session manager).
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm finalize")
end)

----------------------------------------------------------------- config ----
hl.config({
  -- X11 apps render at scale 1 and get scaled by XWayland - without this
  -- they would double-scale and blur
  xwayland = { force_zero_scaling = true },

  input = {
    kb_layout = "@kbLayout@",
    kb_variant = "@kbVariant@",
    follow_mouse = 1,
    touchpad = { tap_to_click = true },
  },

  general = {
    gaps_in = 8,
    -- top 0: the bar zone (Theme.barHeight) already includes the uniform
    -- 32px spacing below the pills
    gaps_out = { top = 0, right = 16, bottom = 16, left = 16 },
    -- Frameless by default; the surface look (surfaces.lua, below) raises
    -- this to 4 under solid
    border_size = 0,
    col = {
      active_border = "rgba(7aa2f7ee)",   -- Tokyo Night; session.lua follows the wallpaper
      inactive_border = "rgba(00000000)", -- inactive: no border at all
    },
    layout = "dwindle",
  },

  decoration = {
    rounding = 24, -- matches the island radius (IslandPanel)
    -- No visible window shadows here; the glass look brings its own
    -- (surfaces.lua). hyprglass turns shadows back on (its window glass needs
    -- the decoration in the pipeline), so they are zero-sized and transparent
    -- instead: Hyprland's default 4px dark shadow read as a border
    shadow = { enabled = false, range = 0, color = "rgba(00000000)" },
    blur = {
      enabled = true,
      -- Strong: only the modal scrims and special workspaces use Hyprland
      -- blur (windows have no_blur; hyprglass does their glass)
      size = 8,
      passes = 3,
      special = true,
      brightness = 0.60,
      contrast = 0.75,
    },
    active_opacity = 1.0,
    -- Per surface look (surfaces.lua): 0.9 under glass/blur, 1.0 opaque
    inactive_opacity = 0.90,
  },

  animations = { enabled = true },

  dwindle = {
    preserve_split = true,
    force_split = 2,
  },

  -- The scratchpad hides on a workspace switch
  binds = { hide_special_on_workspace_change = true },

  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    focus_on_activate = true,
    vrr = 1, -- variable refresh rate
    -- Keep drawing the desktop under the lock screen: its fades
    -- (quickshell/modules/lock, hyprlock.conf for the fallback) then
    -- crossfade desktop <-> lock instead of passing through black. The
    -- lock screen itself is opaque, nothing shows through once it is up
    session_lock_xray = true,
    -- A lock client that died (crash, killed) can be replaced: lock-screen.sh
    -- then hands the session to hyprlock instead of leaving a dead lock
    allow_session_lock_restore = true,
  },
})

------------------------------------------------------------- animations ----
-- One motion language, modelled on Apple's: whatever moves is a spring
-- (physics, so a window that gets re-tiled mid-flight keeps its momentum
-- instead of restarting a curve), whatever only fades uses an ease-out.
-- Springs are specified like Apple's - response in seconds and damping
-- fraction - and converted for Hyprland (mass 1). The shell uses the same
-- springs (Theme.springs in Quickshell). Springs ignore `speed`; Hyprland
-- still requires the field.
local function spring(name, response, damping)
  local w = 2 * math.pi / response
  hl.curve(name, { type = "spring", mass = 1, stiffness = w * w, dampening = 2 * damping * w })
end
-- Tuned to feel instant: ~100ms to 90 % of the way, still by ~170ms
spring("pop",    0.22, 0.85)  -- opening windows: settles with a whisper of overshoot
spring("snappy", 0.18, 0.92)  -- re-tiling, moving, resizing
spring("glide",  0.24, 1.00)  -- workspace slides: no bounce, like Spaces; a bit calmer
                              -- than the rest, but stiff enough that the tail doesn't creep

-- Fades: an expressive ease-out for things arriving, a short ease-in-out
-- for things leaving
hl.curve("arrive", { type = "bezier", points = { { 0.16, 1 },   { 0.3, 1 } } })
hl.curve("leave",  { type = "bezier", points = { { 0.4, 0 },    { 0.6, 1 } } })

hl.animation({ leaf = "global",           enabled = true, speed = 3,   bezier = "arrive" })
hl.animation({ leaf = "windows",          enabled = true, speed = 1,   spring = "snappy" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 1,   spring = "pop",    style = "popin 88%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 0.9, bezier = "leave",  style = "popin 94%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 1,   spring = "snappy" })
hl.animation({ leaf = "fadeIn",           enabled = true, speed = 1,   bezier = "arrive" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 0.8, bezier = "leave" })
-- Focus changes: border colour and inactive opacity crossfade
hl.animation({ leaf = "fade",             enabled = true, speed = 1.4, bezier = "arrive" })
hl.animation({ leaf = "border",           enabled = true, speed = 1.4, bezier = "arrive" })
-- Shell surfaces (sheets, picker, power confirm) animate themselves in QML;
-- the compositor only fades them, at the modals' calmer pace (the islands
-- live inside the bar's surface and are not affected)
hl.animation({ leaf = "layers",           enabled = true, speed = 1.8, bezier = "arrive" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 1.8, bezier = "arrive", style = "fade" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.1, bezier = "leave",  style = "fade" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 1.5, bezier = "arrive" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1,   bezier = "leave" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 1,   spring = "glide",  style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 1,   spring = "glide",  style = "slidefadevert 20%" })

-------------------------------------------------------------- hyprglass ----
-- Liquid Glass on transparent windows and the shell (modules/hyprglass.nix).
-- The plugin is loaded on start; it re-runs this config once it is
-- up, so this block only runs when hl.plugin.hyprglass exists.
-- The look itself (glass, blur, or off under solid/flat) is the surface
-- mode below. Presets and layer rules commit on a config reload only, so
-- just the static parts live here; default_theme and the wallpaper tint
-- come from session.lua.
if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass
  hg.config({ default_theme = "dark" })
  -- Glass on the shell too: the quickshell bar/island layer renders a
  -- translucent base (Theme.qml) and hyprglass fills the drawn regions.
  -- No preset here: the surface look picks the shell preset live
  -- (layers.preset), and a preset named in the rule would always win.
  -- The threshold lies below the thin base under glass (Theme.bg, 0.14)
  hg.layer("qs-bar", { mask_threshold = 0.05, mask_feather = 0.09 })
  -- The fullscreen sheets take this name under glass only (Theme.clearType);
  -- the other looks blur them with the modal-scrims rule below
  hg.layer("glass-sheet", { mask_threshold = 0.05, mask_feather = 0.09 })
end

---------------------------------------------------------------- surface ----
-- Surface look: glass | blur | solid | flat (Quick Settings > Appearance,
-- surface-set.sh) - hyprglass values, window frame and dimming per mode,
-- defined in surfaces.lua, plus the
-- shell presets it registers. Applied from the saved state on start and
-- on every reload; pcall keeps a missing link from breaking the config.
if pcall(dofile, os.getenv("HOME") .. "/.config/hypr/surfaces.lua") then
  if hl.plugin.hyprglass then surface_presets(hl.plugin.hyprglass) end
  surface_apply(surface_saved())
end
-- Border in the wallpaper's colors, dark or light glass (session.lua)
if session then colors_apply() end

------------------------------------------------------------------ rules ----
-- Selection overlays (slurp for screenshots, hyprpicker) appear and vanish
-- instantly: a fading overlay would end up in the screenshot
hl.layer_rule({ name = "instant-overlays", match = { namespace = "^(selection|hyprpicker|isola-stage)$" }, no_anim = true })
-- Blur behind the fullscreen modal scrims
hl.layer_rule({
  name = "modal-scrims",
  match = { namespace = "^(power-confirm|shortcuts|activity|software-update|wallpaper-picker|speed-test|auth-prompt)$" },
  blur = true,
})

-- Ignore apps that ask to be maximized on launch (kitty remembers its last
-- window state and would cover the whole workspace after one SUPER+ALT+F)
hl.window_rule({ name = "no-self-maximize", match = { class = "^(.*)$" }, suppress_event = "maximize" })
-- Dialogs and small tools open floating
hl.window_rule({ name = "float-tools",   match = { class = "^(pavucontrol|nm-connection-editor)$" }, float = true })
hl.window_rule({ name = "float-dialogs", match = { title = "^(Open File|Save File|Choose File)$" }, float = true })
-- No Hyprland blur on any window: it would overpaint the hyprglass
-- backdrop on transparent surfaces (terminals, translucent GTK4 apps)
hl.window_rule({ name = "no-blur", match = { class = "^(.*)$" }, no_blur = true })
-- Chrome (browser + web-app windows, class chrome-<url>-Default) stays
-- solid: compositor opacity fades the text along with the window (unlike
-- kitty or Zen, whose own backgrounds are translucent while text stays crisp)
hl.window_rule({ name = "chrome-solid", match = { class = "^(google-chrome|chrome-.*)$" }, opacity = "1.0 1.0" })
-- App workspaces "behind the 0": the AI panel on 11, then isola.apps
@appRules@

------------------------------------------------------------------ binds ----
-- `uwsm app --`: apps get their own systemd scope in app-graphical.slice
-- instead of piling up inside the compositor's unit (crash isolation,
-- journal, clean stop on logout)
local app     = "uwsm app -- "
local term    = app .. "@terminal@"
local scripts = os.getenv("HOME") .. "/.config/isola/scripts/"

-- Helpers that keep the bind lines uniform for the shortcut sheet:
--   section("Title")                      sheet section for the binds below
--   bind("MODS + key", "Label", dsp, f?)  one bind, label doubles as description
--   bind_run("MODS", "Label", fn)         the 1..0 number row (fn(i, key))
local function section(_) end
local function bind(keys, label, dsp, flags)
  flags = flags or {}
  flags.description = label
  return hl.bind(keys, dsp, flags)
end
local function bind_run(mods, label, fn)
  -- keycodes of the number row (layout independent): 1..9, 0
  for i = 1, 10 do
    hl.bind(mods .. " + code:" .. (9 + i), fn(i), { description = label .. " " .. i })
  end
end
local function exec(cmd) return hl.dsp.exec_cmd(cmd) end
local function script(name) return hl.dsp.exec_cmd(scripts .. name) end

section("Apps")
bind("SUPER + RETURN",          "Terminal",                exec(term))
bind("SUPER + SHIFT + F",       "Files",                   exec(app .. "nautilus --new-window"))
bind("SUPER + E",               "Files",                   exec(app .. "nautilus --new-window")) -- Windows habit
bind("SUPER + SHIFT + N",       "Editor",                  exec(term .. " -e nvim"))
bind("SUPER + CTRL + T",        "Activity monitor",        exec("qs ipc call activity toggle"))
bind("CTRL + SHIFT + ESCAPE",   "Activity monitor",        exec("qs ipc call activity toggle")) -- Windows habit
bind("SUPER + R",               "Screen recording",        script("toggle-record.sh"))
bind("ALT + PRINT",             "Screen recording",        script("toggle-record.sh"))
bind("SUPER + L",               "Lock screen",             script("lock-screen.sh"))
bind("SUPER + CTRL + L",        "Lock screen",             script("lock-screen.sh"))
@appBinds@

section("Shell")
bind("SUPER + SPACE",           "App launcher",            exec("qs ipc call launcher toggle"))
bind("SUPER + V",               "Clipboard history",       exec("qs ipc call launcher clipboard"))
bind("SUPER + CTRL + SPACE",    "Wallpaper picker",        exec("qs ipc call wallpaper toggle"))
bind("SUPER + ESCAPE",          "Power menu",              exec("qs ipc call power toggle"))
bind("SUPER + K",               "This sheet",              exec("qs ipc call shortcuts toggle"))
bind("SUPER + N",               "Notifications",           exec("qs ipc call notifications toggle"))
@shellBinds@

section("Notifications")
bind("SUPER + COMMA",           "Dismiss latest",          exec("qs ipc call notifications closeLatest"))
bind("SUPER + SHIFT + COMMA",   "Dismiss all",             exec("qs ipc call notifications closeAll"))
bind("SUPER + CTRL + COMMA",    "Do not disturb",          exec("qs ipc call notifications dnd"))

section("Toggles")
bind("SUPER + BACKSPACE",        "Transparency",           script("toggle-opacity.sh"))
bind("SUPER + SHIFT + BACKSPACE","Window gaps",            script("toggle-gaps.sh"))
bind("SUPER + CTRL + I",         "Caffeine (idle lock)",   script("toggle-caffeine.sh"))
bind("SUPER + CTRL + N",         "Night light",            script("toggle-nightlight.sh"))
bind("SUPER + CTRL + Z",         "Zoom in",                script("zoom.sh in"))
bind("SUPER + CTRL + ALT + Z",   "Zoom reset",             script("zoom.sh reset"))

section("Capture")
bind("PRINT",                   "Screenshot region",       script("screenshot.sh region"))
bind("SHIFT + PRINT",           "Screenshot screen",       script("screenshot.sh full"))
bind("SUPER + SHIFT + S",       "Screenshot region",       script("screenshot.sh region"))
bind("SUPER + PRINT",           "Pick color under cursor", exec("hyprpicker -a"))

section("Windows")
bind("SUPER + SHIFT + Q",       "Close window",            hl.dsp.window.close())
bind("CTRL + ALT + DELETE",     "Close all windows",       script("close-all-windows.sh"))
bind("SUPER + J",               "Toggle split direction",  hl.dsp.layout("togglesplit"))
bind("SUPER + P",               "Pseudo tile",             hl.dsp.window.pseudo())
bind("SUPER + T",               "Toggle floating",         hl.dsp.window.float())
bind("SUPER + F",               "Fullscreen",              hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + CTRL + F",        "Fullscreen inside tile",  hl.dsp.window.fullscreen_state({ internal = 0, client = 2 }))
bind("SUPER + ALT + F",         "Maximize",                hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + O",               "Pop out & pin window",    script("window-pop.sh"))
bind("ALT + TAB",               "Next window",             function()
  hl.dispatch(hl.dsp.window.cycle_next())
  hl.dispatch(hl.dsp.window.bring_to_top())
end)
bind("ALT + SHIFT + TAB",       "Previous window",         function()
  hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
  hl.dispatch(hl.dsp.window.bring_to_top())
end)
-- by position (the - and = keys on a US keyboard), so every layout has them
bind("SUPER + code:20",         "Shrink width",            hl.dsp.window.resize({ x = -100, y = 0, relative = true }))
bind("SUPER + code:21",         "Grow width",              hl.dsp.window.resize({ x = 100, y = 0, relative = true }))
bind("SUPER + SHIFT + code:20", "Shrink height",           hl.dsp.window.resize({ x = 0, y = -100, relative = true }))
bind("SUPER + SHIFT + code:21", "Grow height",             hl.dsp.window.resize({ x = 0, y = 100, relative = true }))

section("Focus")
bind("SUPER + left",            "Focus left",              hl.dsp.focus({ direction = "left" }))
bind("SUPER + down",            "Focus down",              hl.dsp.focus({ direction = "down" }))
bind("SUPER + up",              "Focus up",                hl.dsp.focus({ direction = "up" }))
bind("SUPER + right",           "Focus right",             hl.dsp.focus({ direction = "right" }))
bind("SUPER + SHIFT + left",    "Swap left",               hl.dsp.window.swap({ direction = "left" }))
bind("SUPER + SHIFT + down",    "Swap down",               hl.dsp.window.swap({ direction = "down" }))
bind("SUPER + SHIFT + up",      "Swap up",                 hl.dsp.window.swap({ direction = "up" }))
bind("SUPER + SHIFT + right",   "Swap right",              hl.dsp.window.swap({ direction = "right" }))

section("Groups")
bind("SUPER + SHIFT + G",       "Toggle group",            hl.dsp.group.toggle())
bind("SUPER + ALT + G",         "Leave group",             hl.dsp.window.move({ out_of_group = true }))
bind("SUPER + ALT + left",      "Join group left",         hl.dsp.window.move({ into_group = "left" }))
bind("SUPER + ALT + right",     "Join group right",        hl.dsp.window.move({ into_group = "right" }))
bind("SUPER + ALT + up",        "Join group up",           hl.dsp.window.move({ into_group = "up" }))
bind("SUPER + ALT + down",      "Join group down",         hl.dsp.window.move({ into_group = "down" }))
bind("SUPER + ALT + TAB",       "Next tab in group",       hl.dsp.group.next())
bind("SUPER + ALT + SHIFT + TAB","Previous tab in group",  hl.dsp.group.prev())
bind("SUPER + CTRL + left",     "Previous tab in group",   hl.dsp.group.prev())
bind("SUPER + CTRL + right",    "Next tab in group",       hl.dsp.group.next())

section("Workspaces")
bind_run("SUPER",               "Go to workspace",         function(i) return hl.dsp.focus({ workspace = i }) end)
bind_run("SUPER + SHIFT",       "Move window to workspace", function(i) return hl.dsp.window.move({ workspace = i, follow = true }) end)
bind_run("SUPER + SHIFT + ALT", "Move window silently",    function(i) return hl.dsp.window.move({ workspace = i, follow = false }) end)
bind("SUPER + CTRL + S",        "Scratchpad",              hl.dsp.workspace.toggle_special("scratchpad"))
bind("SUPER + ALT + S",         "Send to scratchpad",      hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))
bind("SUPER + TAB",             "Next workspace",          hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + SHIFT + TAB",     "Previous workspace",      hl.dsp.focus({ workspace = "e-1" }))
bind("SUPER + CTRL + TAB",      "Last workspace",          hl.dsp.focus({ workspace = "previous" }))
-- Scroll steps through the OPEN workspaces only, never into an empty one
-- (wheel down = next, like scrolling down a page), in the bar's order (by id: 1-10, then the app
-- workspaces), and stops at either end instead of wrapping around
-- like e+1/e-1 do: a wrap sent the bar's capsule flying back the other
-- way while you kept scrolling in one direction.
local function scroll_workspace(step)
  return function()
    local cur = hl.get_active_workspace()
    if not cur or not cur.id then return end
    local target
    for _, ws in ipairs(hl.get_workspaces()) do
      local id = ws.id
      -- named workspaces have negative ids; the bar doesn't show them
      if id and id > 0 and not ws.special
        and (step > 0 and id > cur.id or step < 0 and id < cur.id)
        and (not target or step > 0 and id < target or step < 0 and id > target) then
        target = id
      end
    end
    if target then hl.dispatch(hl.dsp.focus({ workspace = target })) end
  end
end
bind("SUPER + mouse_down",      "Scroll to next workspace", scroll_workspace(1))
bind("SUPER + mouse_up",        "Scroll to previous workspace", scroll_workspace(-1))

section("Monitors")
bind("CTRL + ALT + TAB",        "Next monitor",            hl.dsp.focus({ monitor = "+1" }))
bind("CTRL + ALT + SHIFT + TAB","Previous monitor",        hl.dsp.focus({ monitor = "-1" }))
bind("SUPER + SHIFT + ALT + left",  "Move workspace left",  hl.dsp.workspace.move({ monitor = "l" }))
bind("SUPER + SHIFT + ALT + right", "Move workspace right", hl.dsp.workspace.move({ monitor = "r" }))
bind("SUPER + SHIFT + ALT + up",    "Move workspace up",    hl.dsp.workspace.move({ monitor = "u" }))
bind("SUPER + SHIFT + ALT + down",  "Move workspace down",  hl.dsp.workspace.move({ monitor = "d" }))

section("Media")
-- The OSD shows up in the bar's center pill
bind("XF86AudioRaiseVolume",    "Volume up",               exec("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"))
bind("XF86AudioLowerVolume",    "Volume down",             exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
bind("XF86AudioMute",           "Mute",                    exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
bind("XF86AudioPlay",           "Play / pause",            exec("playerctl play-pause"))
bind("XF86AudioNext",           "Next track",              exec("playerctl next"))
bind("XF86AudioPrev",           "Previous track",          exec("playerctl previous"))

section("Mouse")
bind("SUPER + mouse:272",       "Drag window",             hl.dsp.window.drag(),   { mouse = true })
bind("SUPER + mouse:273",       "Resize window",           hl.dsp.window.resize(), { mouse = true })

@extraConfig@
