-- Surface looks (Quick Settings > Appearance > Surface):
--   glass  clear liquid glass: barely blurred, a lens rim that bends what
--          is behind it, a lit bevel, a focus light on the active window;
--          frosts where other windows are behind it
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
-- lingers after a switch. Theme tint (theme-apply.sh) is left alone.
--
-- The CRT filter (Appearance > Filter > CRT) rides along here, because this
-- file is applied on start, on every reload and after every theme change:
-- crt.frag (linked next to this file) runs over the finished frame, on top
-- of whatever theme and surface are picked. toggle-crt.sh switches it live
-- through crt_apply().

local STATE = os.getenv("HOME") .. "/.local/state/quickshell/surface-mode"
local CRT_STATE = os.getenv("HOME") .. "/.local/state/quickshell/crt-filter"
local CRT_SHADER = os.getenv("HOME") .. "/.config/hypr/crt.frag"

local GLASS = {
  blur = {
    enabled = true,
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
    enabled = true,
    -- Low blur on purpose: the wallpaper stays sharp enough to read shapes
    -- through the pane; the effect lives in the edges, not in frosting
    blur_strength = 0.3, blur_iterations = 2, noise_strength = 0.0,
    -- A faint dome magnifies what is behind like a slab of glass;
    -- refraction past the documented cap bends the rim hard (unclamped)
    refraction_strength = 1.3, refraction_flow = 0.0, refraction_spread = 0.0,
    lens_distortion = 0.25, chromatic_aberration = 2.2,
    -- Lens edge: a 34px rim that bends and stretches the background,
    -- splits it into rainbow fringes where it is steepest and mirrors
    -- the surroundings - this is what reads as thick glass
    edge_thickness = 0.06, edge_thickness_px = 34.0, edge_height = 55.0, fresnel_reflection = 0.55,
    specular_strength = 1.0, specular_angle = 0.0,
    -- Edge glow mostly in the colors behind the glass
    fresnel_strength = 0.5, fresnel_tint = 0.6,
    -- Lit line along the edge, light from the top left, shadow opposite
    bevel_strength = 1.0, bevel_size = 2.0, bevel_color = 0xffffff00, bevel_tint = 0.4,
    bevel_angle = 315.0, bevel_shadow = 0.5,
    -- Focus without a frame: light along the active window's edge
    focus_light = 0.8,
    -- Clear over the wallpaper, frosted where windows stack behind
    frost = 0.8, frost_blur = 2.0,
    -- Vibrant like Apple's materials; adaptive_dim holds bright spots
    -- behind the clearer glass down so text stays readable
    dark  = { brightness = 0.95, contrast = 1.05, saturation = 1.25, vibrancy = 0.35, vibrancy_darkness = 0.0, adaptive_dim = 0.35, adaptive_boost = 0.0 },
    light = { brightness = 1.05, contrast = 1.0, saturation = 1.25, vibrancy = 0.3, vibrancy_darkness = 0.0, adaptive_dim = 0.0, adaptive_boost = 0.2 },
    -- Contour: every pill and island gets its own rim, bevel and bend
    -- (alpha would put them on the bar layer's rectangle instead)
    layers = { enabled = true, mask_mode = "contour", preset = "shell_glass" },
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
  -- Glass pills: a rim scaled to their 44px height, so most of a pill is
  -- lens - Apple's look - with rainbow fringes along it; a touch more
  -- blur than the windows keeps the islands' small type readable
  hg.preset("shell_glass", {
    blur_strength = 0.8, blur_iterations = 2, chromatic_aberration = 1.4,
    edge_thickness_px = 16.0, edge_height = 26.0,
  })
end

-- Window frame per mode. border_size 4 matches the island frame
-- (IslandPanel); the accent color itself comes from theme-apply.sh.
local FRAME = {
  glass = { border = 0, inactive_opacity = 0.9, dim = false },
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

function surface_apply(mode)
  if not FRAME[mode] then mode = "blur" end
  local hg = hl.plugin and hl.plugin.hyprglass
  if hg then hg.config(GLASS[mode] or { enabled = false }) end
  local frame = FRAME[mode]
  hl.config({
    general = { border_size = frame.border },
    decoration = {
      inactive_opacity = frame.inactive_opacity, dim_inactive = frame.dim, dim_strength = 0.12,
      -- hyprglass forces shadows on for its window glass and nothing turns
      -- them off again: keep them invisible in every mode, or Hyprland's
      -- default 4px dark shadow reads as a border (same as hyprland.lua,
      -- here so it holds before a rebuild too)
      shadow = { range = 0, color = "rgba(00000000)" },
    },
  })
  crt_apply()
end
