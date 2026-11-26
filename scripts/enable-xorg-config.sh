#!/usr/bin/env sh
# System-wide X11 settings the session depends on:
# - keyboard layout with Right Alt as Compose (read by ~/.XCompose and the i3 watchdog)
# - NVIDIA PowerMizer settings, only when an NVIDIA GPU is present
# Safe to run again.

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)

sudo localectl set-x11-keymap us pc105 "" compose:ralt
printf 'X11 keymap set to us with compose:ralt\n'

if lspci 2>/dev/null | grep -qi 'vga.*nvidia\|3d.*nvidia'; then
  sudo install -Dm644 "$repo_dir/system/xorg/20-nvidia.conf" /etc/X11/xorg.conf.d/20-nvidia.conf
  printf 'installed NVIDIA xorg config\n'
else
  printf 'no NVIDIA GPU found, skipping NVIDIA xorg config\n'
fi
