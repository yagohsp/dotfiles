#!/usr/bin/env sh
# Compiles the small native helpers that live as source in the stow tree.
# The binaries are gitignored; they are rebuilt when the source is newer.

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
i3_scripts="$repo_dir/stow/.config/i3/scripts"

src="$i3_scripts/mouse-side-buttons.c"
bin="$i3_scripts/mouse-side-buttons"

if [ ! -x "$bin" ] || [ "$src" -nt "$bin" ]; then
  gcc -O2 -o "$bin" "$src" -lX11
  printf 'built %s\n' "$bin"
else
  printf 'mouse-side-buttons is up to date\n'
fi
