#!/usr/bin/env sh
# Fresh-install entry point for an Arch-based system (Arch, CachyOS, EndeavourOS...).
# Run as your normal user, from a TTY or a terminal:
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/yagohsp/dotfiles/x11/bootstrap.sh)"
# or, after cloning: ~/dotfiles/bootstrap.sh
# Extra arguments are passed to scripts/run-all.sh (see run-all.sh --help).
#
# The repo must live at ~/dotfiles: i3, the udev monitor trigger and the
# theme scripts refer to that path.

set -eu

repo_url="${DOTFILES_REPO:-https://github.com/yagohsp/dotfiles.git}"
branch="${DOTFILES_BRANCH:-x11}"
repo_dir="$HOME/dotfiles"

if [ "$(id -u)" -eq 0 ]; then
  printf 'run this as your normal user; sudo is used where needed\n' >&2
  exit 1
fi

if ! command -v pacman >/dev/null 2>&1; then
  printf 'this setup needs an Arch-based distro (pacman not found)\n' >&2
  exit 1
fi

sudo pacman -Syu --needed --noconfirm base-devel git

if [ ! -d "$repo_dir/.git" ]; then
  git clone --branch "$branch" "$repo_url" "$repo_dir"
fi

if ! command -v paru >/dev/null 2>&1; then
  # CachyOS ships paru in its repo; elsewhere build it from the AUR
  if ! sudo pacman -S --needed --noconfirm paru 2>/dev/null; then
    build_dir=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$build_dir/paru-bin"
    (cd "$build_dir/paru-bin" && makepkg -si --noconfirm)
    rm -rf "$build_dir"
  fi
fi

exec "$repo_dir/scripts/run-all.sh" "$@"
