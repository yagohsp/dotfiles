#!/usr/bin/env sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)

config_source="$repo_dir/system/keyd/default.conf"
config_target="/etc/keyd/default.conf"

if ! command -v keyd >/dev/null 2>&1; then
  sudo pacman -S --needed --noconfirm keyd
fi

keyd check "$config_source"
sudo install -Dm644 "$config_source" "$config_target"
sudo systemctl enable --now keyd
sudo keyd reload

printf 'keyd remapping enabled\n'
