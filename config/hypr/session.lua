-- The settings picked at runtime, read from their state files: display
-- scale, HDR, and the wallpaper's colors.
--
-- hyprland.lua applies them while it loads, so they hold from the first
-- frame and survive every config reload. A `nixos-rebuild switch` that
-- changes the config makes Hyprland reload it, and everything set through
-- `hyprctl eval` before is gone. The scripts (monitor_apply in lib.sh,
-- theme-apply.sh) switch live through the same functions.
--
-- Linked to ~/.config/hypr/session.lua. Surface look and CRT filter: surfaces.lua.

-- The login screen (greeter.nix) has no home of its own and reads a copy
local STATE = (os.getenv("QS_STATE_DIR") or os.getenv("HOME") .. "/.local/state/quickshell") .. "/"

local function read(name)
  local f = io.open(STATE .. name, "r")
  if not f then return "" end
  local text = f:read("*a") or ""
  f:close()
  return text
end

-- The one monitor rule: every output at its highest resolution, and among
-- those modes the highest refresh rate (highrr would sort the other way
-- round and could pick 1440p@240 over 4K@144). hl.monitor replaces the
-- whole rule, so scale (display-scale.sh; without a choice Hyprland's own guess) and HDR
-- (toggle-hdr.sh) always go out together. Fields a rule leaves out keep
-- their last value, so both HDR states name everything.
-- HDR: PQ with 10-bit color, tone mapped to what the EDID reports (hdredid).
-- Hyprland's defaults for SDR content inside HDR look wrong: white at 80 nits (dim), black lifted to 0.2 nits
-- (gray), piecewise sRGB decoding (washed-out shadows). SDR now decodes as
-- gamma 2.2 like the monitor shows it in SDR mode, black is black, and SDR
-- white sits at 250 nits.
-- display_mode is set by whoever loads this file (isola.monitorMode).
function display_apply()
  local scale = tonumber(read("display-scale"):match("[%d.]+") or "")
  if not scale or scale < 0.5 or scale > 4 then scale = "auto" end
  local hdr = read("hdr"):match("%a+") == "on"
  hl.monitor({
    output = "", mode = display_mode or "highres", position = "auto", scale = scale,
    cm = hdr and "hdredid" or "srgb",
    bitdepth = hdr and 10 or 8,
    sdr_eotf = hdr and "gamma22" or "default",
    sdr_min_luminance = hdr and 0.005 or 0.2,
    sdr_max_luminance = hdr and 250 or 80,
  })
end

-- Border and glass tint from the wallpaper palette (theme-gen.sh writes
-- colors.json). The tint is theme-level (dark/light table), because preset
-- variants set at runtime don't apply; default_theme picks the variant.
function colors_apply()
  local palette = read("colors.json")
  local function color(key) return palette:match('"' .. key .. '"%s*:%s*"#?(%x%x%x%x%x%x)"') end
  local accent, bg = color("accent"), color("bg")
  if accent then
    hl.config({ general = { col = { active_border = "rgba(" .. accent .. "ee)", inactive_border = "rgba(00000000)" } } })
  end
  local hg = hl.plugin and hl.plugin.hyprglass
  if hg then
    local mode = read("color-scheme"):match("%a+") == "light" and "light" or "dark"
    hg.config({ default_theme = mode })
    if bg then hg.config({ [mode] = { tint_color = tonumber(bg .. "26", 16) } }) end
  end
end
