#!/usr/bin/env sh
# Installs what the shell configs load but no package provides:
# tmux plugins (tpm) and the asdf runtimes pinned in ~/.tool-versions.
# Safe to run again.

set -eu

tpm_dir="$HOME/.tmux/plugins/tpm"

if [ ! -d "$tpm_dir" ]; then
  git clone --depth 1 https://github.com/tmux-plugins/tpm "$tpm_dir"
fi
# install_plugins reads the @plugin lines straight from ~/.tmux.conf
"$tpm_dir/bin/install_plugins" || printf 'tpm: plugin install failed, press prefix+I inside tmux\n' >&2

tool_versions="$HOME/.tool-versions"
if command -v asdf >/dev/null 2>&1 && [ -f "$tool_versions" ]; then
  awk '!/^#/ && NF { print $1 }' "$tool_versions" | sort -u | while read -r plugin; do
    asdf plugin add "$plugin" >/dev/null 2>&1 || true
  done
  # A runtime that fails to build should not abort the rest of the setup
  (cd "$HOME" && asdf install) || printf 'asdf: some runtimes failed to install, rerun `asdf install` in ~\n' >&2
fi

printf 'shell tools installed\n'
