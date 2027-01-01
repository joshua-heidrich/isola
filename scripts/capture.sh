#!/usr/bin/env bash
# Unified capture backend for the bar's capture island (and the screenshot /
# toggle-record.sh binds).
#   capture.sh shot   <full|region> <compressed|source> [now]
#   capture.sh record <full|region> <compressed|source>   (toggles: stops a running recording)
#   capture.sh stop
# A screenshot is the screen as it was when it was asked for: it is taken first and
# the region is cut out of it afterwards, while hyprpicker holds the picture still.
# So a hover, a menu or an animation stays in it, although the pointer leaves
# for the selection. `now` (the binds) does not wait for an island to close.
# Screenshots: source = png, compressed = jpg. Recordings: compressed = mp4
# (x264 defaults), source = lossless mkv (x264 crf 0).
# The bar shows a red dot + timer while ~/.local/state/recording.start exists.
# wf-recorder runs via `uwsm app` (own scope, survives a shell restart); the
# kernel names such a process after its truncated path, so `pgrep -x` cannot
# find it - the pid is kept in recording.pid instead.
# No `set -e` on purpose: a failed signal or notification must not skip the
# state-file cleanup below.
set -uo pipefail

STATE="$HOME/.local/state/recording.start"
PIDFILE="$HOME/.local/state/recording.pid"
VID_DIR="$HOME/Videos/recordings"
PIC_DIR="$HOME/Pictures/screenshots"
STAMP="$(date +%Y-%m-%d_%H-%M-%S)"

# Pid of a live recording, empty otherwise (stale files are cleaned up)
recording_pid() {
  local pid
  pid=$(cat "$PIDFILE" 2>/dev/null) || return 0
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    echo "$pid"
  else
    rm -f "$PIDFILE" "$STATE"
  fi
}

case "${1:-}" in
  shot)
    scope="${2:-full}"
    quality="${3:-compressed}"
    mkdir -p "$PIC_DIR"
    if [ "$quality" = "source" ]; then
      file="$PIC_DIR/$STAMP.png"; fmt=(-quality 30)
    else
      file="$PIC_DIR/$STAMP.jpg"; fmt=(-quality 90)
    fi
    [ "${4:-}" = now ] || sleep 0.35   # let the island finish closing first
    if [ "$scope" = "region" ]; then
      tmp=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/capture.XXXXXX") || exit 1
      frozen=""
      trap '[ -z "$frozen" ] || kill "$frozen" 2>/dev/null; rm -rf "$tmp"' EXIT
      # Uncompressed, which takes a fraction of the time
      grim -t ppm "$tmp/screen.ppm" || exit 1
      hyprpicker --render-inactive --no-zoom >/dev/null 2>&1 &
      frozen=$!
      # Above it, or the clicks would go to the color picker
      for _ in $(seq 40); do hyprctl layers 2>/dev/null | grep -q "namespace: hyprpicker" && break; sleep 0.025; done
      GEO="$(slurp -f '%x %y %w %h')" || exit 0
      kill "$frozen" 2>/dev/null; frozen=""
      # From the layout (logical, it may begin left of 0) to the pixels of the picture,
      # which has the scale of the sharpest monitor
      crop=$(hyprctl monitors -j | python3 -c '
import json, sys
x, y, w, h = map(int, sys.argv[1].split())
on = [m for m in json.load(sys.stdin) if not m.get("disabled")]
s, left, top = max(m["scale"] for m in on), min(m["x"] for m in on), min(m["y"] for m in on)
print("%dx%d+%d+%d" % tuple(round(v * s) for v in (w, h, x - left, y - top)))' "$GEO") || exit 1
      magick "$tmp/screen.ppm" -crop "$crop" +repage "${fmt[@]}" "$file" || exit 1
    elif [ "$quality" = "source" ]; then
      grim -t png "$file"
    else
      grim -t jpeg -q 90 "$file"
    fi
    wl-copy < "$file"
    notify-send -t 2500 -i "$file" "Screenshot" "Copied to clipboard (${file##*/})"
    ;;

  record)
    if [ -n "$(recording_pid)" ]; then exec "$0" stop; fi
    command -v wf-recorder >/dev/null || {
      notify-send -u critical "wf-recorder missing" "run sudo nixos-rebuild switch"
      exit 1
    }
    scope="${2:-full}"
    quality="${3:-compressed}"
    mkdir -p "$VID_DIR"
    sleep 0.35   # let the island finish closing first
    args=()
    if [ "$scope" = "region" ]; then
      GEO="$(slurp)" || exit 0
      args+=(-g "$GEO")
    fi
    if [ "$quality" = "source" ]; then
      file="$VID_DIR/$STAMP.mkv"
      args+=(-c libx264 -p preset=ultrafast -p crf=0)
    else
      file="$VID_DIR/$STAMP.mp4"
    fi
    # uwsm app execs in place, so $! is the wf-recorder pid
    uwsm app -s b -- wf-recorder "${args[@]}" -f "$file" >/dev/null 2>&1 &
    echo "$!" > "$PIDFILE"
    date +%s > "$STATE"
    disown
    notify-send -t 2500 "󰑊 Recording" "Stop: click the timer in the bar"
    ;;

  stop)
    pid=$(recording_pid)
    [ -n "$pid" ] && kill -INT "$pid" 2>/dev/null   # SIGINT finalizes the file
    rm -f "$PIDFILE" "$STATE"
    sleep 0.5
    f=$(ls -t "$VID_DIR"/*.mp4 "$VID_DIR"/*.mkv 2>/dev/null | head -1)
    notify-send "󰕧 Recording stopped" "Saved: ${f##*/}"
    ;;

  *)
    echo "usage: capture.sh shot|record <full|region> <compressed|source> | stop" >&2
    exit 2
    ;;
esac
