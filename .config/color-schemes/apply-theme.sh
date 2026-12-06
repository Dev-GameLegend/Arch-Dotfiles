#!/usr/bin/env bash
# usage: apply-theme.sh <theme>
# Copies the chosen theme's file for each app into that app's config, then reloads.
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
theme="${1:?usage: apply-theme.sh <theme>}"
src="$DIR/$theme"
[ -d "$src" ] || { echo "No such theme: $theme" >&2; exit 1; }

log() { printf '\033[1;34m::\033[0m %s\n' "$*"; }

# apply <app> <file in theme folder> <destination>
apply() {
  local dest="$3"
  mkdir -p "$(dirname "$dest")"
  cp "$src/$1/$2" "$dest"
  log "$1 -> $dest"
}

apply hypr   colors.lua  "$CFG/hypr/colors/colors.lua"
apply hypr   hyprlock-colors.conf "$CFG/hypr/colors/hyprlock-colors.conf"
apply yazi   theme.toml  "$CFG/yazi/theme.toml"
# Zed hot-reloads theme files; select the "Switcher" theme once in settings.json.
apply zed    switcher.json "$CFG/zed/themes/switcher.json"
# zsh: colors for fzf / autosuggestions / syntax highlighting (re-read by open shells)
apply zsh    colors.zsh  "$CFG/zsh/colors.zsh"
# starship has no include support: rebuild its config from your base file + the theme palette
if [ -f "$CFG/zsh/starship-base.toml" ]; then
  cat "$CFG/zsh/starship-base.toml" "$src/zsh/starship-palette.toml" > "$CFG/zsh/starship.toml"
  log "zsh -> $CFG/zsh/starship.toml"
fi
# Discord (Vencord / Vesktop): system24 design + generated colors, hot-reloaded by Vencord.
# Whichever settings dir exists gets the file; add your own path here if it differs.
for d in "$CFG/Vencord/settings" "$CFG/vesktop/settings"; do
  [ -d "$d" ] && apply discord quickCss.css "$d/quickCss.css"
done
# Neovim reads $DIR/current and $DIR/<theme>/nvim/colors.lua itself (no copy needed).

echo "$theme" > "$DIR/current"

# reloads (Yazi needs a restart to pick up its theme)
if command -v hyprctl >/dev/null 2>&1; then hyprctl reload >/dev/null 2>&1 || true; fi
log "theme applied: $theme"
