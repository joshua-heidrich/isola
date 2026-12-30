#!/usr/bin/env bash
# Applies the wallpaper-derived color scheme (matugen -> colors.json) to every
# themed component: Hyprland borders, hyprglass tint, kitty, hyprlock, btop,
# Discord (Vencord) and - via theme-gtk.sh - GNOME/GTK. Called by
# theme-gen.sh after matugen ran, and by wallpaper-restore.sh on login
# (idempotent, no matugen run needed).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

OUT="$HOME/.local/state/theme"
load_theme_colors || exit 0
[[ -n "$BG" && -n "$TEXT" && -n "$ACC" ]] || exit 0
mkdir -p "$OUT"

MODE=$(state_get color-scheme dark)
[[ "$MODE" == "light" ]] || MODE=dark

# ---- Hyprland borders, dark or light glass (live) ----
# colors_apply in config/hypr/session.lua; hyprland.lua runs it on every
# config load as well
hl_eval "dofile('$HOME/.config/hypr/session.lua') colors_apply()"

# Re-apply the surface look (glass/blur/solid/flat; survives relogin) and
# with it the tint of the glass
"$HOME/.config/isola/scripts/surface-set.sh" apply || true

# Re-apply the display scale chosen in quick settings
"$HOME/.config/isola/scripts/display-scale.sh" apply || true

# ---- kitty (overrides on top of the base theme; new windows + SIGUSR1) ----
cat > "$OUT/kitty-colors.conf" <<EOC
background #$BG
foreground #$TEXT
cursor #$ACC
cursor_text_color #$BG
selection_background #$ACC
selection_foreground #$ONACC
EOC
# ANSI palette: Tokyo Night as the dark base, Tokyo Night Day as the light
# base (folke/tokyonight.nvim extras), each color tinted 18% toward the
# wallpaper accent so the terminal palette follows the theme while red/green/
# yellow keep their meaning.
if [[ "$MODE" == "light" ]]; then
  BASE=(b4b5b9 f52a65 587539 8c6c3e 2e7de9 9854f1 007197 6172b0 a1a6c5 ff4774 5c8524 a27629 358aff a463ff 007ea8 3760bf)
else
  BASE=(15161e f7768e 9ece6a e0af68 7aa2f7 bb9af7 7dcfff a9b1d6 414868 f7768e 9ece6a e0af68 7aa2f7 bb9af7 7dcfff c0caf5)
fi
i=0
for c in "${BASE[@]}"; do
  r=$(( (16#${c:0:2} * 82 + 16#${ACC:0:2} * 18) / 100 ))
  g=$(( (16#${c:2:2} * 82 + 16#${ACC:2:2} * 18) / 100 ))
  b=$(( (16#${c:4:2} * 82 + 16#${ACC:4:2} * 18) / 100 ))
  printf 'color%d #%02x%02x%02x\n' "$i" "$r" "$g" "$b" >> "$OUT/kitty-colors.conf"
  i=$((i + 1))
done
terminal_dyes
reload_terminals

# ---- hyprlock, the fallback lock screen (modules/home.nix seeds this file with
# Tokyo Night defaults; the Quickshell lock screen follows Theme itself) ----
# Colors and the wallpaper.
WALL=$(state_get wallpaper)
[[ -n "$WALL" && -f "$WALL" ]] || WALL=screenshot
# Password pill per mode: the scheme's pure base, translucent under
# glass/blur (like the bar - the palette surface read gray over dark
# wallpapers), opaque under solid/flat (pure in high contrast)
if surface_translucent; then
  FIELD="rgba($(scheme_base)8c)"
elif [[ "$(state_get contrast-mode high)" == "high" ]]; then
  FIELD="rgb($(scheme_base))"
else
  FIELD="rgb($SURFACE)"
fi
cat > "$OUT/hyprlock-colors.conf" <<EOC
\$accent = rgb($ACC)
\$bg = rgb($BG)
\$fg = rgb($TEXT)
\$danger = rgb($DANGER)
\$caps = rgb(e0af68)
\$field = $FIELD
\$hairline = rgba(${TEXT}2e)
\$wallpaper = $WALL
EOC

# ---- btop ----
mkdir -p "$HOME/.config/btop/themes"
cat > "$HOME/.config/btop/themes/wallpaper.theme" <<EOC
theme[main_bg]="#$BG"
theme[main_fg]="#$TEXT"
theme[title]="#$TEXT"
theme[hi_fg]="#$ACC"
theme[selected_bg]="#$ALT"
theme[selected_fg]="#$ACC"
theme[inactive_fg]="#$DIM"
theme[graph_text]="#$DIM"
theme[proc_misc]="#$ACC"
theme[cpu_box]="#$ALT"
theme[mem_box]="#$ALT"
theme[net_box]="#$ALT"
theme[proc_box]="#$ALT"
theme[div_line]="#$ALT"
theme[temp_start]="#$ACC"
theme[temp_mid]="#$DIM"
theme[temp_end]="#$DANGER"
theme[cpu_start]="#$ACC"
theme[cpu_mid]="#$DIM"
theme[cpu_end]="#$DANGER"
theme[free_start]="#$ACC"
theme[used_start]="#$ACC"
theme[available_start]="#$ACC"
theme[cached_start]="#$DIM"
theme[download_start]="#$ACC"
theme[upload_start]="#$DIM"
EOC
# Running btop instances: SIGUSR2 = "Reloads config file from disk"
pkill -USR2 -x btop 2>/dev/null || true

# ---- Discord (Vencord theme; enable it once in Discord under Themes) ----
if [ -d "$HOME/.config/Vencord" ]; then
mkdir -p "$HOME/.config/Vencord/themes"
cat > "$HOME/.config/Vencord/themes/wallpaper.theme.css" <<EOC
/**
 * @name Wallpaper
 * @author theme-apply.sh
 * @description Colors from the current wallpaper (matugen)
 * @version 1.0
 */
.theme-dark, .theme-darker, .theme-midnight, .visual-refresh {
  --background-primary: #$BG;
  --background-secondary: #$SURFACE;
  --background-secondary-alt: #$ALT;
  --background-tertiary: #$SURFACE;
  --background-floating: #$SURFACE;
  --channeltextarea-background: #$SURFACE;
  --background-base-lowest: #$BG;
  --background-base-lower: #$BG;
  --background-base-low: #$SURFACE;
  --background-surface-high: #$ALT;
  --background-surface-higher: #$ALT;
  --bg-overlay-chat: #$BG;
  --bg-base-primary: #$BG;
  --bg-base-secondary: #$SURFACE;
  --bg-base-tertiary: #$ALT;
  --header-primary: #$TEXT;
  --text-normal: #$TEXT;
  --text-muted: #$DIM;
  --interactive-normal: #$DIM;
  --interactive-hover: #$TEXT;
  --interactive-active: #$TEXT;
  --brand-500: #$ACC;
  --brand-experiment: #$ACC;
  --text-link: #$ACC;
}
EOC
fi

# ---- GNOME / GTK (gsettings + gtk.css) ----
"$HOME/.config/isola/scripts/theme-gtk.sh" || true
