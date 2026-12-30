#!/usr/bin/env bash
# Surface look for windows and the shell (Quick Settings > Appearance):
#   surface-set.sh glass|blur|solid|flat   switch
#   surface-set.sh apply                   re-apply the saved mode (login,
#                                          contrast toggle, after a reload)
# State: ~/.local/state/quickshell/surface-mode (Theme.qml watches it).
#   glass  clear liquid glass, kitty background_opacity 0.16 on pure base
#          (milk: 0.30, the plugin draws the terminals listed in surfaces.lua)
#   blur   frosted glass, kitty background_opacity 0.55 on pure base
#   solid  opaque, 4px accent frame on active windows and open islands
#   flat   opaque, frameless
# The Hyprland side (hyprglass values, border, dimming) lives in
# config/hypr/surfaces.lua; kitty picks its opacity up live via SIGUSR1
# (dynamic_background_opacity).
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

MODE_CONF="$HOME/.local/state/theme/kitty-mode.conf"
SURFACES="$HOME/.config/hypr/surfaces.lua"
mkdir -p "$(dirname "$MODE_CONF")"

arg=${1:-apply}
case "$arg" in
  apply) mode=$(state_get surface-mode blur) ;;
  glass|blur|solid|flat) mode=$arg ;;
  *) echo "usage: surface-set.sh glass|blur|solid|flat|apply" >&2; exit 2 ;;
esac
case "$mode" in glass|blur|solid|flat) ;; *) mode=blur ;; esac
state_set surface-mode "$mode"
if [ "$arg" != apply ] && [ -z "${SURFACE_FOLLOWS:-}" ]; then
  # Chosen by hand: nothing to go back to. Scenes only exist in glass, on anything else they are the
  # plain shell (bar-style.sh)
  state_set surface-before ""
  [ "$mode" != glass ] && [ "$(state_get bar-style pills)" = scenes ] && state_set bar-style pills
fi

hl_eval "dofile('$SURFACES') surface_apply('$mode')"

case "$mode" in
  glass) if surface_milk; then
    # Milk: the plugin draws the terminal itself and reads its type off what kitty painted
    # (liquid-glass/terminal.frag). The less ground, the finer it can tell them apart. Faint
    # and dim type is a step stronger than elsewhere: it has to be read on a calm pane
    { printf 'background_opacity 0.30\nbackground #%s\nforeground #%s\n' "$(scheme_base)" "$(terminal_ink)"
      # A program that paints its whole page in a color of its own leaves nothing to tell its type
      # by: the grounds of the common ones are let through (neovim, tokyonight, catppuccin, gruvbox,
      # and btop in the colors of the wallpaper: theme-apply.sh), and the lines they mark (neovim,
      # claude) become a veil. kitty takes seven
      page=""; load_theme_colors && page=" #$BG"
      if [ "$(state_get color-scheme dark)" = light ]; then
        line=c9cbd6; printf 'dim_opacity 0.93\ncolor8 #6a6f8f\n'
        echo 'transparent_background_colors #e0e2ea #e1e2e7 #eff1f5 #fbf1c7 #c4c6cd@0.55 #f0f0f0@0.55'"$page"
      else
        line=3c3f4c; printf 'dim_opacity 0.92\ncolor8 #8289ad\n'
        echo 'transparent_background_colors #14161b #1a1b26 #1e1e2e #282828 #2c2e33@0.55 #373737@0.55'"$page"
      fi
      # Selected type keeps its colors: behind it stands a mark, which the plugin makes dyed glass
      printf '%s\n' 'text_fg_override_threshold 3 ratio' "selection_background #$(terminal_mark)" 'selection_foreground none'
      # Splits part at a hairline, and the tabs keep clear of the corner of the pane
      if [ -n "$page" ]; then
        printf '%s\n' "active_border_color #$ACC" "inactive_border_color #$line" "tab_bar_margin_color #$(scheme_base)" 'tab_bar_margin_width 28' 'tab_bar_margin_height 14 8' \
          "active_tab_background #$(terminal_mark)" "active_tab_foreground #$(terminal_ink)" 'active_tab_font_style bold' \
          'tab_bar_style separator' "tab_separator ''" "tab_title_template ' {title} '" "inactive_tab_background #$(scheme_base)" "inactive_tab_foreground #$(terminal_ink)"
      fi
    } > "$MODE_CONF"
    terminal_dyes
  else
    # The glass brings its own ground for text (tones and tint in
    # surfaces.lua), a veil on top only dulls its colors. Pure base
    # (scheme_base, lib.sh): black stays black behind the terminal
    printf 'background_opacity 0.16\nbackground #%s\n' "$(scheme_base)" > "$MODE_CONF"
  fi ;;
  blur)
    printf 'background_opacity 0.55\nbackground #%s\n' "$(scheme_base)" > "$MODE_CONF"
    ;;
  *)
    if [ "$(state_get contrast-mode high)" = "normal" ]; then
      # Normal contrast: the wallpaper theme bg from kitty-colors.conf stays
      printf 'background_opacity 1.0\n' > "$MODE_CONF"
    else
      # High contrast: pure black in dark mode, pure white in light (matches
      # the shell base in Theme.qml). kitty-mode.conf is included after
      # kitty-colors.conf, so this wins over the wallpaper bg.
      [ "$(state_get color-scheme dark)" = "light" ] && SOLID_BG="#ffffff" || SOLID_BG="#000000"
      printf 'background_opacity 1.0\nbackground %s\n' "$SOLID_BG" > "$MODE_CONF"
    fi
    ;;
esac

reload_terminals

# On a real switch: regenerate the GTK palette (its translucency
# follows the surface; theme-apply's own surface-set call is the
# idempotent apply path)
if [ "$arg" != "apply" ]; then
  "$HOME/.config/isola/scripts/theme-apply.sh" >/dev/null 2>&1 || true
fi
