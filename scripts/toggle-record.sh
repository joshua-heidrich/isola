#!/usr/bin/env bash
# Screen recording toggle (SUPER+R, ALT+PRINT): region recording as mp4;
# a second call stops it. Thin wrapper around capture.sh, the bar's backend.
set -euo pipefail
exec "$HOME/.config/isola/scripts/capture.sh" record region compressed
