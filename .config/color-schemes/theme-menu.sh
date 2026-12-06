#!/usr/bin/env bash
# Opens the theme picker built into the quickshell island (replaces the old rofi menu).
# Keep this file so any existing keybind that calls theme-menu.sh keeps working.
exec qs -c island ipc call island toggleThemePicker
