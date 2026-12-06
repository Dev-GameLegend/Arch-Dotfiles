# Arch Dotfiles

This is my first Arch + Hyprland setup.

Includes: Hyprland, Quickshell, Neovim (LazyVim), zsh + Starship, yazi, zed, and a theme switcher.

## Installation

```sh
sudo pacman -S git zsh
git clone https://github.com/Dev-GameLegend/Arch-Dotfiles.git
cp -r Arch-Dotfiles/.config/* ~/.config/
cp Arch-Dotfiles/.zshrc ~/
sh Arch-Dotfiles/install-zsh-plugins.sh
sudo cp Arch-Dotfiles/system-zshenv /etc/zsh/zshenv
chsh -s /usr/bin/zsh
```

Log out and back in, then open a new terminal.

## Note

The wallpapers are not in this repo. Put them in `~/Pictures/walls`.
