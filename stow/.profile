export BROWSER=brave
export EDITOR=nvim
export QT_QPA_PLATFORMTHEME="qt6ct"
export GTK2_RC_FILES="$HOME/.gtkrc-2.0"

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
# End of LM Studio CLI section

xset r rate 250 20
