#!/usr/bin/env bash
# Generates/refreshes thumbnails for the wallpaper picker: <file>.jpg for every
# picture and for videos without one of the same name (in parallel), then says
# "pictures" and goes on with <file>.gif for videos, a few seconds that play on
# the selected tile (one after another, a 4K video keeps all cores busy).
# Skips what is newer than its source; prunes orphans.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"

SRC="$HOME/Pictures/wallpapers"
OUT="$HOME/.cache/wallpaper-thumbs"
mkdir -p "$OUT"
tmp=$(mktemp -d "$OUT/.new.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

picture() { # <file> <name>
  local from=$1
  if is_video "$1"; then video_still "$1" "$tmp/$2.png"; from="$tmp/$2.png"; fi
  magick "$from" -resize 1300x812^ -quality 90 "$tmp/$2.jpg"
  mv "$tmp/$2.jpg" "$OUT/$2.jpg"
}
preview() {
  ffmpeg -v error -nostdin -y -t 6 -i "$1" -filter_complex \
    "fps=12,scale='min(640,iw)':-2:flags=area,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
    "$tmp/$2.gif"
  mv "$tmp/$2.gif" "$OUT/$2.gif"
}

shopt -s nullglob nocaseglob
outdated() { [[ ! -f "$2" || "$1" -nt "$2" ]]; }
files=("$SRC"/*.{png,jpg,jpeg,webp,webm,mp4,mkv,mov,gif})
for f in "${files[@]}"; do
  n=$(basename "$f")
  outdated "$f" "$OUT/$n.jpg" || continue
  if is_video "$f" && other_version "$f" >/dev/null; then continue; fi
  picture "$f" "$n" &
done
wait
echo pictures
for f in "${files[@]}"; do
  n=$(basename "$f")
  if is_video "$f" && outdated "$f" "$OUT/$n.gif"; then preview "$f" "$n"; fi
done

# Prune thumbnails whose source is gone
for t in "$OUT"/*.{jpg,gif}; do
  src_name="$(basename "${t%.*}")"
  [[ -f "$SRC/$src_name" ]] || rm -f "$t"
done
exit 0
