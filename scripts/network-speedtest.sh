#!/usr/bin/env bash
# Live internet speed for one direction (Mbps once per second on stdout):
# parallel curl workers against fast.com endpoints, throughput sampled
# from the interface counters. Backend of the bar's
# speed test overlay (SpeedTest.qml). Usage: network-speedtest.sh down|up
# The overlay ends it after 12 s. Nothing here outlives `limit`, whatever happens:
# a shell that reloads or quits kills this script with SIGKILL, and then no trap
# runs. So every worker and every curl has its own end.
set -euo pipefail

direction="${1:-}"
probe=1.1.1.1
parallel=8
url_count=3
limit=20     # seconds of traffic, at most

case "$direction" in
  down | up)
    ;;
  *)
    echo "usage: network-speedtest.sh down|up" >&2
    exit 2
    ;;
esac

format_mbps() {
  awk -v value="$1" 'BEGIN {
    if (value <= 0) print "0.0"
    else if (value < 10) printf "%.1f\n", value
    else printf "%.0f\n", value
  }'
}

iface=$(ip route get "$probe" 2>/dev/null | awk '{ for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit } }')

if [[ -z $iface || ! -r /sys/class/net/$iface/statistics/rx_bytes || ! -r /sys/class/net/$iface/statistics/tx_bytes ]]; then
  echo "No active network interface" >&2
  exit 1
fi

if ! command -v curl >/dev/null; then
  echo "curl is required" >&2
  exit 1
fi

fast_token="YXNkZmFzZGxmbnNkYWZoYXNkZmhrYWxm"
fast_api_url="https://api.fast.com/netflix/speedtest/v2?https=true&token=$fast_token&urlCount=$url_count"

fast_urls=$(curl -fsS --max-time 5 "$fast_api_url" 2>/dev/null | grep -oP '"url":\s*"\K[^"]+' || true)

if [[ -z $fast_urls ]]; then
  echo "Failed to fetch speed test endpoints" >&2
  exit 1
fi

traffic_pids=()

cleanup() {
  local pid
  for pid in "${traffic_pids[@]}"; do
    [[ -n $pid ]] || continue
    pkill -TERM -P "$pid" 2>/dev/null || true
    kill "$pid" 2>/dev/null || true
  done
  for pid in "${traffic_pids[@]}"; do
    [[ -n $pid ]] || continue
    wait "$pid" 2>/dev/null || true
  done
}
trap cleanup EXIT
trap 'exit 1' PIPE TERM HUP INT

end=$((SECONDS + limit))
# Time that is left, for as long as the script itself is there
left() { kill -0 $$ 2>/dev/null && (( end > SECONDS )) && echo $((end - SECONDS)); }

# Round-robin across the returned URLs so we spread load across Netflix OCA nodes.
traffic_worker() {
  local urls=("$@")
  local url_count=${#urls[@]}
  local idx=$RANDOM time
  if [[ $direction == "down" ]]; then
    while time=$(left); do
      url=${urls[$((idx % url_count))]}
      curl -fsS --max-time "$time" -o /dev/null "$url" 2>/dev/null || return
      idx=$((idx + 1))
    done
  else
    while time=$(left); do
      url=${urls[$((idx % url_count))]}
      dd if=/dev/zero bs=1M count=64 2>/dev/null | curl -fsS --max-time "$time" -o /dev/null -X POST --data-binary @- "$url" 2>/dev/null || return
      idx=$((idx + 1))
    done
  fi
}

for (( i = 0; i < parallel; i++ )); do
  traffic_worker $fast_urls &
  traffic_pids+=("$!")
done

rx_before=$(cat "/sys/class/net/$iface/statistics/rx_bytes")
tx_before=$(cat "/sys/class/net/$iface/statistics/tx_bytes")

any_alive() {
  local pid
  for pid in "${traffic_pids[@]}"; do
    [[ -n $pid ]] || continue
    if kill -0 "$pid" 2>/dev/null; then
      return 0
    fi
  done
  return 1
}

while any_alive && (( SECONDS < end )); do
  sleep 1
  rx_after=$(cat "/sys/class/net/$iface/statistics/rx_bytes")
  tx_after=$(cat "/sys/class/net/$iface/statistics/tx_bytes")

  if [[ $direction == "down" ]]; then
    rate=$(awk -v before="$rx_before" -v after="$rx_after" 'BEGIN {
      if (after < before) print 0
      else print (after - before) * 8 / 1000000
    }')
  else
    rate=$(awk -v before="$tx_before" -v after="$tx_after" 'BEGIN {
      if (after < before) print 0
      else print (after - before) * 8 / 1000000
    }')
  fi

  format_mbps "$rate"
  rx_before=$rx_after
  tx_before=$tx_after
done
