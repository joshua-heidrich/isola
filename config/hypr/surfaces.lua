-- What windows and the shell are made of: liquid glass, drawn by our own optics
-- (../../liquid-glass). Windows are calm, tinted panes with a thick rounded rim that
-- bends what is behind it and splits it into a spectrum; the shell is milk glass, and
-- its type a window to the wallpaper.
--
-- Linked to ~/.config/hypr/surfaces.lua. hyprland.lua applies it on start and on every
-- config reload; surface-set.sh loads this file through `hyprctl eval`, so edits here
-- apply without a rebuild.
--
-- Another material can be added (docs/desktop.md, "Looks"):
-- ~/.config/isola/looks/materials/<name>/material.lua returns { glass = the values of
-- hyprglass, nil turns it off; frame = like `frame` below }.
--
-- Only global hyprglass values on purpose: the plugin commits presets and
-- layer rules on a config reload only, so they cannot switch at runtime.
-- A material has to set every key that OWN has, or something of it lingers.
--
-- The CRT filter (Appearance > Filter > CRT) rides along here, because this
-- file is applied on start, on every reload and after every theme change:
-- crt.frag (linked next to this file) runs over the finished frame, on top
-- of whatever theme and surface are picked. toggle-crt.sh switches it live
-- through crt_apply().

local STATE = os.getenv("HOME") .. "/.local/state/quickshell/surface-mode"
local COLORS = os.getenv("HOME") .. "/.local/state/quickshell/colors.json"
local DESIGN = os.getenv("HOME") .. "/.local/state/quickshell/bar-style"
local DYES = os.getenv("HOME") .. "/.local/state/theme/terminal-dyes"
local CRT_STATE = os.getenv("HOME") .. "/.local/state/quickshell/crt-filter"
local CRT_SHADER = os.getenv("HOME") .. "/.config/hypr/crt.frag"

local LOOKS = os.getenv("HOME") .. "/.config/isola/looks"

local OWN = {
  glass = {
    -- milk: islands and chips of milk glass, type a window to the wallpaper
    -- (liquid-glass/milk.frag). matter: no panes at all, every letter and sign is a
    -- piece of glass (matter.frag), for a look that asks for it. Both are off for
    -- one with panes of its own (surface_apply)
    enabled = true, liquid = true, milk = true, matter = false, drawn_region = true,
    -- Terminals in milk as well, by window class, separated by commas: their type is clear
    -- glass (liquid-glass/terminal.frag). They need a ground that lets something through
    -- (surface-set.sh writes kitty's); one that is opaque is drawn as it is
    terminals = "kitty, org.ai.panel",
    -- terminal_dyes: which cells in them are dyed glass (written by scripts/lib.sh)
    -- What the keys mean to our optics: liquid-glass/Liquid.hpp.
    -- The body: blurred enough to be calm ground for text, clear enough to
    -- know what is behind it
    blur_strength = 1.5, blur_iterations = 2, noise_strength = 0.0,
    -- The rim: 30px of rounded wall on glass 60px thick, bent like real
    -- glass (1.0) and seen sharper than the body
    edge_thickness = 0.06, edge_thickness_px = 30.0, edge_height = 60.0,
    refraction_strength = 1.0, refraction_spread = 1.0, refraction_flow = 0.0, lens_distortion = 0.0,
    -- The prism: how wide the rim splits what it bends, and the light in it
    chromatic_aberration = 1.5, fresnel_reflection = 0.35,
    -- The lamp stands top left: a hairline that is bright where the edge
    -- faces it and where the light leaves again, almost gone in between
    bevel_strength = 0.9, bevel_size = 1.2, bevel_angle = 315.0,
    bevel_color = 0xffffff00, bevel_tint = 0.0,
    specular_strength = 0.22, specular_angle = 0.0, fresnel_strength = 0.35, fresnel_tint = 0.0,
    -- The shadow under pills and islands (windows: `frame` below)
    bevel_shadow = 0.38,
    -- Focus without a frame: more light along the active window's edge
    focus_light = 0.45,
    -- Milkier where windows stack behind, so their text does not show through
    frost = 0.8, frost_blur = 2.0,
    -- adaptive_dim: how far white is pulled down in dark glass, and black up
    -- in light glass. Everything in between keeps its hue and its order
    dark  = { brightness = 0.92, contrast = 1.0, saturation = 1.6, vibrancy = 0.45, vibrancy_darkness = 0.0, adaptive_dim = 0.36, adaptive_boost = 0.0 },
    light = { brightness = 0.92, contrast = 1.0, saturation = 1.35, vibrancy = 0.28, vibrancy_darkness = 0.0, adaptive_dim = 0.62, adaptive_boost = 0.0 },
    layers = { enabled = true, mask_mode = "alpha", preset = "shell_glass" },
  },
  -- The window frame. Its color comes from theme-apply.sh
  frame = {
    border = 0, inactive_opacity = 0.9, dim = false,
    -- Wide and soft, falling down: the pane floats. Anything tight
    -- or dark reads as a border around the window
    shadow = { range = 44, render_power = 3, offset = { 0, 12 }, color = "rgba(00000066)", color_inactive = "rgba(00000033)" },
  },
}

-- Shell presets (quickshell bar + islands, the qs-bar layer). A preset
-- value beats every global one, so each holds only what the shell does
-- differently from the windows; the rest follows the values above. Presets
-- commit on a config reload only, so hyprland.lua registers them while
-- loading, and a material picks one live through layers.preset (the qs-bar
-- layer rule must not name a preset, it would win).
function surface_presets(hg)
  -- Glass pills: a rim scaled to their 44px height, so most of a pill is lens
  hg.preset("shell_glass", { edge_thickness_px = 17.0, edge_height = 34.0 })
end

-- First word of a state file, nil when it is missing
local function state_word(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local word = (f:read("*l") or ""):match("^%s*([%w-]+)")
  f:close()
  return word
end

-- What an added material is like; nil when there is none of that name
local function added(mode)
  local ok, material = pcall(dofile, LOOKS .. "/materials/" .. mode .. "/material.lua")
  return ok and type(material) == "table" and material.frame and material or nil
end

-- The saved mode (surface-set.sh writes it), glass when unset or not there
function surface_saved()
  local mode = state_word(STATE)
  return mode and added(mode) and mode or "glass"
end

-- The look that was added and is in use, as the text of its Look.qml; nil for Sukashi's own
local function look_added()
  local f = io.open(LOOKS .. "/" .. (state_word(DESIGN) or "pills") .. "/Look.qml", "r")
  if not f then return nil end
  local text = f:read("*a") or ""
  f:close()
  return text
end

-- CRT filter on or off (toggle-crt.sh writes the state). Its glow reaches
-- past the damaged region, so with the filter any change redraws the full
-- monitor (damage tracking 1); nothing is drawn while the screen is idle
function crt_apply()
  local on = state_word(CRT_STATE) == "on"
  hl.config({
    decoration = { screen_shader = on and CRT_SHADER or "" },
    debug = { damage_tracking = on and 1 or 2 },
  })
end

-- Tints for dark and light glass from the wallpaper's palette. An added
-- material takes a veil of the background. Liquid glass is dyed through with a deep
-- (light: a pale) shade of the accent: white behind it turns into the
-- theme's hue; with a near-black tint it would turn gray
local function tints(mode)
  local f = io.open(COLORS, "r")
  if not f then return nil end
  local palette = f:read("*a") or ""
  f:close()
  local function color(key) return palette:match('"' .. key .. '"%s*:%s*"#?(%x%x%x%x%x%x)"') end
  local accent, bg = color("accent"), color("bg")
  if mode ~= "glass" then
    local veil = bg and tonumber(bg .. "26", 16)
    return veil, veil
  end
  if not accent then return nil end
  local rgb = {}
  for pair in accent:gmatch("%x%x") do rgb[#rgb + 1] = tonumber(pair, 16) / 255 end
  local low, high = math.min(table.unpack(rgb)), math.max(table.unpack(rgb))
  -- The accent's hue between two brightnesses, as RRGGBBAA
  local function shade(from, to, alpha)
    local value = 0
    for _, c in ipairs(rgb) do
      local k = (c - low) / math.max(high - low, 0.001)
      value = value * 256 + math.floor((from + (to - from) * k) * 255 + 0.5)
    end
    return value * 256 + alpha
  end
  return shade(0.06, 0.30, 0x4d), shade(0.86, 1.0, 0x40)
end

-- Without the options the loaded plugin does not have. After an update that is the one of
-- before until the next login, and an unknown option in a config costs all binds (Hyprland
-- goes into its emergency mode)
local function known(look)
  local out = {}
  for key, value in pairs(look) do
    if type(value) == "table" or hl.get_config("plugin.hyprglass." .. key) ~= nil then out[key] = value end
  end
  return out
end

function surface_apply(mode)
  local other = mode ~= "glass" and added(mode) or nil
  if not other then mode = "glass" end
  local hg = hl.plugin and hl.plugin.hyprglass
  if hg then
    local look = (other or OWN).glass
    -- A blur behind milk need not keep up with a video in full
    if look then look.layers.live_resample_fps = 30 end
    if not other then
      -- Sukashi is milk. A look has panes of its own, or none: property string optics: "matter"
      local design = look_added()
      look.milk, look.matter = not design, design ~= nil and design:find('optics: "matter"', 1, true) ~= nil
      -- Contour: every pill and island of a look is a pane of its own
      -- (alpha would make the whole bar layer one)
      look.layers.mask_mode = (look.milk or look.matter) and "alpha" or "contour"
      if look.milk then look.layers.live_resample_fps = 15 end
    end
    if look and look.milk then
      local f = io.open(DYES, "r")
      if f then look.terminal_dyes = f:read("*l") or ""; f:close() end
    end
    hg.config(look and known(look) or { enabled = false })
    local dark, light = tints(mode)
    if dark then hg.config({ dark = { tint_color = dark }, light = { tint_color = light } }) end
  end
  local frame = (other or OWN).frame
  hl.config({
    general = { border_size = frame.border },
    decoration = {
      inactive_opacity = frame.inactive_opacity, dim_inactive = frame.dim, dim_strength = 0.12,
      -- hyprglass forces shadows on for its window glass and nothing turns
      -- them off again: keep them invisible where a material has none, or
      -- Hyprland's default 4px dark shadow reads as a border
      shadow = frame.shadow or { range = 0, offset = { 0, 0 }, color = "rgba(00000000)", color_inactive = "rgba(00000000)" },
    },
  })
  crt_apply()
end
