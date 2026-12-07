#!/usr/bin/env sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)

# ddcutil talks to monitors over /dev/i2c-*, which only exists with i2c-dev loaded
sudo install -Dm644 "$repo_dir/system/modules-load.d/i2c-dev.conf" /etc/modules-load.d/i2c-dev.conf
sudo modprobe i2c-dev

printf 'i2c-dev loaded at boot (ddcutil monitor control)\n'
