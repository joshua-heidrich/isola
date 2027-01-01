#!/usr/bin/env bash
# Screenshot binds (PRINT = region, SHIFT+PRINT = full, SUPER+SHIFT+S =
# region): png to ~/Pictures/screenshots + clipboard, of the moment the key was
# pressed (hover and menus included). Thin wrapper around capture.sh, the bar's
# backend.
set -euo pipefail
case "${1:-region}" in
  region|full) exec "$HOME/.config/isola/scripts/capture.sh" shot "$1" source now ;;
  *) echo "usage: screenshot.sh [region|full]" >&2; exit 2 ;;
esac
