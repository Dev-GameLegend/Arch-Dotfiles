# color-schemes

Palette-driven theme switcher. One palette per theme in `palettes/<name>.sh`;
`generate.sh <name>` builds `<name>/`; `apply-theme.sh <name>` copies it into each app and reloads.

    ./generate.sh nord        # (re)build one theme from palettes/nord.sh
    ./apply-theme.sh nord     # apply it
    # or open the picker in the shell:  qs -c island ipc call island toggleThemePicker

## Apps it themes (destinations under ~/.config)
| App | File written |
|---|---|
| Hyprland (and the quickshell island) | hypr/colors/colors.lua |
| Hyprlock | hypr/colors/hyprlock-colors.conf |
| Yazi (>= 25.5, whole file replaced) | yazi/theme.toml |
| Zed (select the "Switcher" theme once) | zed/themes/switcher.json |
| zsh (fzf, autosuggest, syntax highlight) | zsh/colors.zsh |
| Starship (needs zsh/starship-base.toml, palette = "switcher") | zsh/starship.toml |
| Discord (Vencord/Vesktop) | Vencord/settings/quickCss.css or vesktop/settings/quickCss.css |
| Neovim (reads this folder directly) | color-schemes/current + <theme>/nvim/colors.lua |

## New machine
1. `chmod +x *.sh`
2. `./apply-theme.sh <theme>` once (creates hypr/colors/*, which Hyprland and the island read)
3. Start Hyprland / `qs -c island`
