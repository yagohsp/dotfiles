#!/usr/bin/env sh
# Optional: keeps a HyperX Cloud Flight headset from auto powering off by playing
# a near-inaudible tone into it (user service, needs PipeWire).
#   enable-hyperx-keepalive.sh            install and start the service
#   enable-hyperx-keepalive.sh --disable  stop it and remove the links
# Safe to run again.

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
src="$repo_dir/optional/hyperx-keepalive"
bin_target="$HOME/.local/bin/hyperx-keepalive"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
unit_target="$unit_dir/hyperx-keepalive.service"

if [ "${1:-}" = "--disable" ]; then
  systemctl --user disable --now hyperx-keepalive.service 2>/dev/null || true
  rm -f "$bin_target" "$unit_target"
  systemctl --user daemon-reload || true
  printf 'hyperx keepalive disabled\n'
  exit 0
fi

mkdir -p "$(dirname "$bin_target")" "$unit_dir"
ln -sfn "$src/hyperx-keepalive" "$bin_target"
ln -sfn "$src/hyperx-keepalive.service" "$unit_target"
systemctl --user daemon-reload
systemctl --user enable --now hyperx-keepalive.service

printf 'hyperx keepalive enabled\n'
