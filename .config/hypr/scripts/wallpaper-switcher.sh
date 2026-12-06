#!/usr/bin/env bash
# wallpaper-switcher.sh
# Apply a wallpaper via hyprpaper. The picker UI is the quickshell island (SUPER + W).
#
# Usage:
#   wallpaper-switcher.sh --random   # apply a random wallpaper, no menu
#   wallpaper-switcher.sh --set FILE # apply FILE (used by the quickshell island)
#
# Env overrides: WALL_DIR, MONITOR (empty = all monitors), FIT

set -euo pipefail

WALL_DIR="${WALL_DIR:-$HOME/Pictures/walls}"
MONITOR="${MONITOR-eDP-1}"
FIT="${FIT:-cover}"
CONF="$HOME/.config/hypr/hyprpaper.conf"

notify() {
  command -v notify-send >/dev/null 2>&1 && notify-send -a wallpaper "$@" || true
}

# ---- collect images ---------------------------------------------------------
mapfile -t WALLS < <(
  find "$WALL_DIR" -maxdepth 1 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) |
    sort
)

if [ "${#WALLS[@]}" -eq 0 ]; then
  notify "No wallpapers found" "Nothing in $WALL_DIR"
  echo "No images found in $WALL_DIR" >&2
  exit 1
fi

# ---- apply ------------------------------------------------------------------
apply() {
  local img="$1"

  # make sure hyprpaper is running
  if ! pgrep -x hyprpaper >/dev/null; then
    hyprpaper >/dev/null 2>&1 &
    disown
    sleep 1
  fi

  # live change (hyprpaper >= 0.8 IPC; no preload needed)
  hyprctl hyprpaper wallpaper "${MONITOR},${img},${FIT}" >/dev/null

  # persist so it survives restarts / re-logins
  cat >"$CONF" <<EOF
wallpaper {
    monitor = ${MONITOR}
    path = ${img}
    fit_mode = ${FIT}
}
splash = false
EOF

  notify "Wallpaper set" "$(basename "$img")"
}

# ---- random mode ------------------------------------------------------------
if [ "${1:-}" = "--random" ]; then
  apply "${WALLS[RANDOM % ${#WALLS[@]}]}"
  exit 0
fi

# ---- set a specific file (used by the quickshell island's wallpaper picker) --
if [ "${1:-}" = "--set" ]; then
  [ -f "${2:-}" ] || {
    echo "missing file: ${2:-}" >&2
    exit 1
  }
  apply "$2"
  exit 0
fi

echo "usage: ${0##*/} --random | --set FILE" >&2
exit 1
