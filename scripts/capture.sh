#!/usr/bin/env bash
# Unified capture backend for the bar's capture island (and the screenshot /
# toggle-record.sh binds).
#   capture.sh shot   <full|region> <compressed|source>
#   capture.sh record <full|region> <compressed|source>   (toggles: stops a running recording)
#   capture.sh stop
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
      file="$PIC_DIR/$STAMP.png"; fmt=(-t png)
    else
      file="$PIC_DIR/$STAMP.jpg"; fmt=(-t jpeg -q 90)
    fi
    sleep 0.35   # let the island finish closing first
    if [ "$scope" = "region" ]; then
      GEO="$(slurp)" || exit 0
      grim "${fmt[@]}" -g "$GEO" "$file"
    else
      grim "${fmt[@]}" "$file"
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
