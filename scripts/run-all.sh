#!/usr/bin/env sh
# Sets up the whole desktop. Safe to rerun.
#
# Optional steps are asked once and the answers saved to setup.local (gitignored),
# so later runs don't ask again. Flags override the saved answers:
#   --hyperx / --no-hyperx                          HyperX headset keepalive service
#   --disable-login-manager / --keep-login-manager  tty1 autologin + startx instead of a display manager
#   --defaults                                      don't ask; unanswered options default to no

set -eu

script_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
choices_file="$repo_dir/setup.local"

HYPERX_KEEPALIVE=""
DISABLE_LOGIN_MANAGER=""
[ -f "$choices_file" ] && . "$choices_file"

ask=1
for arg in "$@"; do
  case "$arg" in
    --hyperx) HYPERX_KEEPALIVE=yes ;;
    --no-hyperx) HYPERX_KEEPALIVE=no ;;
    --disable-login-manager) DISABLE_LOGIN_MANAGER=yes ;;
    --keep-login-manager) DISABLE_LOGIN_MANAGER=no ;;
    --defaults) ask=0 ;;
    -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf 'unknown option: %s\n' "$arg" >&2; exit 1 ;;
  esac
done

# choose VAR "question": keeps a value already set, otherwise asks (default no)
choose() {
  eval "current=\${$1}"
  [ -n "$current" ] && return 0
  answer=no
  if [ "$ask" -eq 1 ] && [ -t 0 ]; then
    printf '%s [y/N] ' "$2"
    read -r reply || reply=""
    case "$reply" in [yYsS]*) answer=yes ;; esac
  fi
  eval "$1=$answer"
}

choose HYPERX_KEEPALIVE "Enable the HyperX Cloud Flight keepalive (stops the headset from auto powering off)?"
choose DISABLE_LOGIN_MANAGER "Replace the login manager with tty1 autologin + startx?"

cat > "$choices_file" <<EOF
# Answers for scripts/run-all.sh optional steps (yes/no). Edit or pass flags to change.
HYPERX_KEEPALIVE=$HYPERX_KEEPALIVE
DISABLE_LOGIN_MANAGER=$DISABLE_LOGIN_MANAGER
EOF

# Steps that need a running graphical/audio session only warn when it isn't there yet
soft() {
  "$@" || printf 'warning: %s failed (it may need a running session; rerun after logging in)\n' "$(basename "$1")" >&2
}

"$script_dir/install-packages.sh"
"$script_dir/enable-package-sync.sh"
"$script_dir/enable-monitor-watch.sh"
"$script_dir/enable-backlight.sh"
"$script_dir/enable-ddc.sh"
"$script_dir/enable-keyd.sh"
"$script_dir/enable-xorg-config.sh"
"$script_dir/apply-stow.sh"
"$script_dir/build-local-tools.sh"
"$script_dir/install-yshell.sh"
"$script_dir/install-shell-tools.sh"
"$script_dir/set-default-shell.sh"
soft "$script_dir/detect-monitors.sh"
soft "$script_dir/refresh-audio-outputs"

if [ "$HYPERX_KEEPALIVE" = yes ]; then
  soft "$script_dir/enable-hyperx-keepalive.sh"
else
  "$script_dir/enable-hyperx-keepalive.sh" --disable >/dev/null
fi

# Last: from inside a display-manager session this ends the session
if [ "$DISABLE_LOGIN_MANAGER" = yes ]; then
  "$script_dir/disable-login-manager.sh"
fi

printf 'dotfiles setup complete\n'
