-- Surface looks (Quick Settings > Appearance > Surface):
--   glass  liquid glass, drawn by our own optics (../../liquid-glass). Windows
--          are calm, tinted panes with a thick rounded rim that bends what is
--          behind it and splits it into a spectrum. The shell has no panes at
--          all: its letters, digits and signs are the glass
--   blur   frosted material: deep saturated blur with a fine grain and
--          rainbow fringes along the edges, no light (glow, shine, dome)
--   solid  opaque, accent frame on the active window and open islands
--   flat   opaque and frameless; inactive windows dim a touch instead
--
-- Linked to ~/.config/hypr/surfaces.lua. hyprland.lua applies
-- the saved mode on start and on every config reload; surface-set.sh loads
-- this file through `hyprctl eval` to switch live, so edits here apply
-- without a rebuild.
--
-- Only global hyprglass values on purpose: the plugin commits presets and
-- layer rules on a config reload only, so they cannot switch at runtime.
-- Both glass looks set the same full key set, so nothing of the other one
-- lingers after a switch, and the tint follows the look (tints below).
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

local GLASS = {
  blur = {
    -- drawn_region: the shell's layer covers the whole screen, but only the
    -- parts it draws in (Bar.qml) are ever redrawn. liquid: our own optics
    enabled = true, liquid = false, drawn_region = true, terminals = "",
    -- Frosted material in the spirit of Apple's: a deep, even blur, the
    -- backdrop saturated so it reads as color instead of gray, a fine
    -- grain that keeps the blur gradients from banding, and rainbow
    -- fringes along the edges. No light: no edge glow or specular shine,
    -- no lens dome.
    blur_strength = 3.0, blur_iterations = 5, noise_strength = 0.05,
    -- The fringes: chromatic aberration splits the refraction offset into
    -- red and blue, so it needs refraction to work on. Under a 36 px blur
    -- small offsets wash out: 4.0 on 0.4 barely showed, 6.0 on 1.2 was
    -- too much, 5.0 on 0.8 still a bit strong (edge colorfulness measured
    -- on the desktop: 16 without, 17 / 21 / 25 for the three); 4.5 on 0.6
    -- sits between the lower two. A fractional edge zone scales with
    -- the surface: ~130 px on a big window, a hairline on the 44 px bar
    -- pills, which stay clean (a pixel-wide zone would make them mush)
    refraction_strength = 0.6, refraction_flow = 0.0, refraction_spread = 1.0,
    lens_distortion = 0.0, chromatic_aberration = 4.5,
    edge_thickness = 0.08, edge_thickness_px = 0.0, edge_height = 0.0, fresnel_reflection = 0.0,
    specular_strength = 0.0, specular_angle = 0.0,
    fresnel_strength = 0.0, fresnel_tint = 0.0,
    bevel_strength = 0.0, focus_light = 0.0, frost = 0.0,
    -- Vibrant but calm: saturation lifts the colors behind the pane,
    -- vibrancy_darkness keeps that boost out of the blacks (no gray
    -- haze), adaptive_dim holds bright wallpapers down under text
    dark  = { brightness = 1.0, contrast = 1.0, saturation = 1.4, vibrancy = 0.2, vibrancy_darkness = 0.6, adaptive_dim = 0.25, adaptive_boost = 0.0 },
    light = { brightness = 1.03, contrast = 1.0, saturation = 1.3, vibrancy = 0.15, vibrancy_darkness = 0.0, adaptive_dim = 0.0, adaptive_boost = 0.15 },
    -- The shell takes the same material as the windows ("default" = the
    -- global values above, no preset); glass cut to the drawn shapes
    layers = { enabled = true, mask_mode = "alpha", preset = "default" },
  },
  glass = {
    -- milk: islands and chips of milk glass, type a window to the wallpaper
    -- (liquid-glass/milk.frag), the look "pills". matter: no panes at all, every
    -- letter and sign is a piece of glass (matter.frag), the look "scenes".
    -- Off for the designs, which have panes of their own (surface_apply)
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
    -- The shadow under pills and islands (windows: FRAME below)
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
}

-- Shell presets (quickshell bar + islands, the qs-bar layer). A preset
-- value beats every global one, so each holds only what the shell does
-- differently from the windows; the rest follows the look above (blur
-- needs none: its shell uses the windows' values). Presets
-- commit on a config reload only, so hyprland.lua registers them while
-- loading, and the looks pick one live through layers.preset (the qs-bar
-- layer rule must not name a preset, it would win).
function surface_presets(hg)
  -- Glass pills: a rim scaled to their 44px height, so most of a pill is lens
  hg.preset("shell_glass", { edge_thickness_px = 17.0, edge_height = 34.0 })
end

-- Window frame per mode. border_size 4 matches the island frame
-- (IslandPanel); the accent color itself comes from theme-apply.sh.
local FRAME = {
  glass = { border = 0, inactive_opacity = 0.9, dim = false,
            -- Wide and soft, falling down: the pane floats. Anything tight
            -- or dark reads as a border around the window
            shadow = { range = 44, render_power = 3, offset = { 0, 12 }, color = "rgba(00000066)", color_inactive = "rgba(00000033)" } },
  blur  = { border = 0, inactive_opacity = 0.9, dim = false },
  solid = { border = 4, inactive_opacity = 1.0, dim = false },
  flat  = { border = 0, inactive_opacity = 1.0, dim = true },
}

-- First word of a state file, nil when it is missing
local function state_word(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local word = (f:read("*l") or ""):match("^%s*(%a+)")
  f:close()
  return word
end

-- The saved mode (surface-set.sh writes it), blur when unset or unknown
function surface_saved()
  local mode = state_word(STATE)
  return FRAME[mode] and mode or "blur"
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

-- Tints for dark and light glass from the wallpaper's palette. Frosted blur
-- takes a veil of the background. Liquid glass is dyed through with a deep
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
  if not FRAME[mode] then mode = "blur" end
  local hg = hl.plugin and hl.plugin.hyprglass
  if hg then
    local look = GLASS[mode]
    -- A blur behind milk need not keep up with a video in full
    if look then look.layers.live_resample_fps = 30 end
    if look and look.liquid then
      local design = state_word(DESIGN) or "pills"
      look.milk, look.matter = design == "pills", design == "scenes"
      -- Contour: every pill and island of a design is a pane of its own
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
  local frame = FRAME[mode]
  hl.config({
    general = { border_size = frame.border },
    decoration = {
      inactive_opacity = frame.inactive_opacity, dim_inactive = frame.dim, dim_strength = 0.12,
      -- hyprglass forces shadows on for its window glass and nothing turns
      -- them off again: keep them invisible in every look but glass, or
      -- Hyprland's default 4px dark shadow reads as a border
      shadow = frame.shadow or { range = 0, offset = { 0, 0 }, color = "rgba(00000000)", color_inactive = "rgba(00000000)" },
    },
  })
  crt_apply()
end
