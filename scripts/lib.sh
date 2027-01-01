#!/usr/bin/env bash
# Shared helpers for the scripts in this directory. Source it:
#   . "$HOME/.config/isola/scripts/lib.sh"
# Not executable on its own; every function is safe under `set -euo pipefail`.

# Workspace of the AI terminal panel (ai-panel.sh). The window rule in
# modules/home.nix uses the same number; the apps' numbers are sukashi.apps.
AI_WS=11

# Small state files shared with the shell (Theme.qml watches the same files):
# surface-mode, color-scheme, contrast-mode, display-scale, ai-provider, ...
QS_STATE="$HOME/.local/state/quickshell"

# Sukashi is milk glass and nothing else. Looks and materials that were added lie here
# (services/Looks.qml); one that is chosen and not there any more counts as Sukashi's own
LOOKS="$HOME/.config/isola/looks"
look_now() { local look; look=$(state_get bar-style pills); [ -e "$LOOKS/$look/Look.qml" ] && echo "$look" || echo pills; }
surface_now() { local mode; mode=$(state_get surface-mode glass); [ -e "$LOOKS/materials/$mode/material.json" ] && echo "$mode" || echo glass; }
# What a look can be made of: all there is, or what its Look.qml says, as far as it is there
look_materials() {
  local m f all="glass" said="" out=""
  for f in "$LOOKS"/materials/*/material.json; do [ -e "$f" ] && all="$all $(basename "$(dirname "$f")")"; done
  said=$(sed -n 's/.*property var materials: *\[\(.*\)\].*/\1/p' "$LOOKS/$1/Look.qml" 2>/dev/null | tr -d '",' | head -1)
  for m in ${said:-$all}; do [[ " $all " == *" $m "* ]] && out="$out $m"; done
  echo ${out:-glass}
}
# What an added material says about itself: a number or a word behind "key"
material_says() { sed -n 's/.*"'"$2"'" *: *"\{0,1\}\([^",}]*\).*/\1/p' "$LOOKS/materials/$1/material.json" 2>/dev/null | head -1; }
# True when the surface lets the wallpaper through
surface_translucent() { local mode; mode=$(surface_now); [ "$mode" = glass ] || [ "$(material_says "$mode" translucent)" = true ]; }

# Hyprland runs a Lua config: runtime changes are Lua through `hyprctl
# eval` (hl.config / hl.monitor / hl.bind ...), actions are dispatcher
# expressions through `hyprctl dispatch` (the legacy `hyprctl keyword` and
# the old dispatcher names do not exist for Lua configs).
hl_eval() { hyprctl eval "$1" >/dev/null 2>&1 || true; }
hl_dispatch() { hyprctl dispatch "$1" >/dev/null 2>&1 || true; }
# Focus a workspace by id / selector ("previous", "e+1", ...)
focus_ws() {
  case "$1" in
    ''|*[!0-9]*) hl_dispatch "hl.dsp.focus({ workspace = \"$1\" })" ;;
    *)           hl_dispatch "hl.dsp.focus({ workspace = $1 })" ;;
  esac
}
focus_window() { hl_dispatch "hl.dsp.focus({ window = \"address:$1\" })"; }

# Id of the focused workspace (empty if Hyprland is not reachable)
active_ws() {
  hyprctl activeworkspace -j 2>/dev/null \
    | python3 -c 'import json, sys; print(json.load(sys.stdin).get("id", ""))' 2>/dev/null \
    || true
}

# True if a window whose class fully matches the regex exists
has_client() {
  hyprctl clients -j 2>/dev/null | python3 -c '
import json, re, sys
pat = re.compile(sys.argv[1])
sys.exit(0 if any(pat.fullmatch(c.get("class", "")) for c in json.load(sys.stdin)) else 1)
' "$1" 2>/dev/null
}

# The terminal of sukashi.terminal.program. Both understand the options and the remote
# control the scripts use, and either one can talk to the other.
terminal() { cat "$HOME/.config/isola/terminal" 2>/dev/null || echo kitty; }

# SIGUSR1 = reload the config in every running terminal. comm is truncated to
# 15 chars and the Nix wrapper is named differently, so try both.
reload_terminals() {
  pkill -USR1 -x kitty 2>/dev/null || pkill -USR1 -x ".kitty-wrapped" 2>/dev/null || true
  pkill -USR1 -x sukashi-termina 2>/dev/null || true  # comm is limited to 15 bytes
  pkill -USR1 -x isola-terminal 2>/dev/null || true
}

# Nudge hyprglass into re-sampling the layer glass (bar, islands): it
# re-blurs live since 0.8, but a final settle after a wallpaper transition
# does not hurt. Re-focusing the focused window bumps the cache invisibly;
# on an empty workspace a workspace bounce inside one eval (no frame is
# rendered in between) does the same.
glass_refresh() {
  local addr
  addr=$(hyprctl activewindow -j 2>/dev/null \
    | python3 -c 'import json, sys; print(json.load(sys.stdin).get("address", ""))' 2>/dev/null || true)
  if [ -n "$addr" ]; then
    focus_window "$addr"
  else
    local ws
    ws=$(active_ws)
    [ -n "$ws" ] && hl_eval "hl.dispatch(hl.dsp.focus({ workspace = 99 })) hl.dispatch(hl.dsp.focus({ workspace = $ws }))"
  fi
}

# Live wallpapers are videos. Everything but their player (shell/wallpaper.qml)
# works with a still picture of them, the first frame.
is_video() {
  case "${1,,}" in *.webm|*.mp4|*.mkv|*.mov|*.gif) return 0 ;; esac
  return 1
}
# A picture and a video of the same name are one wallpaper in two versions.
# other_version <file>: the video to a picture, the picture to a video, if any
other_version() {
  local base="${1%.*}" ext exts="png jpg jpeg webp"
  is_video "$1" || exts="mp4 webm mkv mov gif"
  for ext in $exts; do
    if [ -f "$base.$ext" ]; then echo "$base.$ext"; return 0; fi
  done
  return 1
}
# video_still <video> <picture>: small videos are pixel art, enlarged with hard edges
video_still() {
  ffmpeg -v error -nostdin -y -i "$1" -frames:v 1 \
    -vf "scale='if(lte(iw,960),iw*ceil(3840/iw),iw)':-1:flags=neighbor,format=rgb24" "$2"
}

# state_get <name> [default] / state_set <name> <value>
state_get() { cat "$QS_STATE/$1" 2>/dev/null || echo "${2:-}"; }
state_set() { mkdir -p "$QS_STATE"; echo "$2" > "$QS_STATE/$1"; }

# Pure base of the color scheme (hex without "#"): what translucent window
# backgrounds sit on, like the shell (Theme.bg). The
# palette bg there laid a gray-tinted veil over black wallpapers; the theme
# color still comes in through the hyprglass tint.
scheme_base() { [ "$(state_get color-scheme dark)" = "light" ] && echo ffffff || echo 000000; }

# The shell is milk glass (Theme.milk): glass, and no look that was added
surface_milk() { [ "$(surface_now)" = glass ] && [ "$(look_now)" = pills ]; }
# The default color of terminal type in milk. The material knows it by this very number
# (liquid-glass/Terminal.cpp) and makes it clear glass, so it is no other neutral one
terminal_ink() { [ "$(state_get color-scheme dark)" = "light" ] && echo 10120f || echo f1f3f0; }

# What stands behind selected type in milk: only a mark, the plugin puts dyed glass in its place
terminal_mark() { [ "$(state_get color-scheme dark)" = "light" ] && echo e3e4e6 || echo 2a2b2d; }
# The grounds of cells which the milk makes dyed glass, for the plugin (terminal_dyes in
# config/hypr/surfaces.lua): the selection in the accent, the palette kitty has (theme-apply.sh),
# and the added and removed lines of claude, which come in colors of their own
terminal_dyes() {
  local theme="$HOME/.local/state/theme" own="#7a2936 #225c2b #b3596b #38a660"
  [ "$(state_get color-scheme dark)" = "light" ] && own="#ffa8b4 #69db7c #d1454b #2f9d44"
  surface_milk && load_theme_colors && [ -f "$theme/kitty-colors.conf" ] || return 0
  { printf '#%s=#%s ' "$(terminal_mark)" "$ACC"
    awk '$1 ~ /^color([1-6]|9|1[0-4])$/ && !seen[$2]++ { printf "%s ", $2 }' "$theme/kitty-colors.conf"
    echo "$own"
  } > "$theme/terminal-dyes"
  # (not to the plugin of before an update, which is loaded until the next login)
  hl_eval "if hl.get_config('plugin.hyprglass.terminal_dyes') then hl.plugin.hyprglass.config({ terminal_dyes = '$(cat "$theme/terminal-dyes")' }) end"
}

# Display scale and HDR from their state files, as one monitor rule
# (display_apply in config/hypr/session.lua, which hyprland.lua uses too)
monitor_apply() { hl_eval "dofile('$HOME/.config/hypr/session.lua') display_apply()"; }

# Loads the matugen palette (colors.json, written by theme-gen.sh) into
# BG SURFACE ALT TEXT DIM ACC ONACC DANGER as 6-digit hex without "#".
# Returns 1 when no palette exists yet (before the first wallpaper pick).
load_theme_colors() {
  [ -f "$QS_STATE/colors.json" ] || return 1
  eval "$(python3 - "$QS_STATE/colors.json" <<'PY'
import json, re, sys
colors = json.load(open(sys.argv[1]))
for var, key in (("BG", "bg"), ("SURFACE", "surface"), ("ALT", "surfaceAlt"),
                 ("TEXT", "text"), ("DIM", "textDim"), ("ACC", "accent"),
                 ("ONACC", "onAccent"), ("DANGER", "danger")):
    m = re.fullmatch(r"#?([0-9a-fA-F]{6})", str(colors.get(key, "")))
    print(f"{var}={m.group(1) if m else ''}")
PY
)"
  # Older palettes have no danger color: fall back to the Tokyo Night red
  DANGER="${DANGER:-f7768e}"
}
