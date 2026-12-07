plugins=(git fzf extract vi-mode)

# vi-mode cursor: block in normal, bar (|) in insert
VI_MODE_SET_CURSOR=true
VI_MODE_CURSOR_NORMAL=2
VI_MODE_CURSOR_INSERT=6
VI_MODE_CURSOR_VISUAL=2

source "$HOME/.config/zsh/base.zsh"

bindkey '^F' autosuggest-accept

eval "$(zoxide init zsh)"
unsetopt correctall

export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"

alias copy="xclip -selection clipboard"

# "<command> copy" + Enter -> copy "<command>" verbatim to the clipboard instead of running it.
# Uses the raw typed text, so quotes/escapes/$vars are preserved exactly. "cmd | copy" still pipes.
_copy_cmd_accept_line() {
  local match mbegin mend
  if [[ $BUFFER =~ '^[[:space:]]*(.*[^|&;[:space:]])[[:space:]]+copy[[:space:]]*$' ]]; then
    local cmd=$match[1]
    print -rn -- "$cmd" | xclip -selection clipboard
    print -rs -- "$cmd"
    BUFFER=''
    zle -M "Copied: $cmd"
  else
    zle .accept-line
  fi
}
zle -N accept-line _copy_cmd_accept_line
alias ca="cursor-agent"
alias car="cursor-agent --resume"

# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/Downloads/google-cloud-sdk/path.zsh.inc" ]; then . "$HOME/Downloads/google-cloud-sdk/path.zsh.inc"; fi

# The next line enables shell command completion for gcloud.
if [ -f "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc" ]; then . "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc"; fi

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
# End of LM Studio CLI section

export PATH="$HOME/Android/Sdk/platform-tools:$PATH"
export ANDROID_HOME="$HOME/Android"

# Machine-local settings and secrets (not versioned)
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

alias vps="ssh yshen@147.93.8.165"
# ---------- NASM / C: build (basm/bc) e build+run (rasm/rc) ----------
# Uso: basm [arq]            rasm [arq] [args do programa...]
#      bc   [arq]            rc   [arq] [args do programa...]
# Sem arquivo: usa o .asm/.c modificado mais recentemente na pasta.
# Aceita "prog", "prog.asm" ou "prog." (tab-complete). Flags extras: CFLAGS_EXTRA / NASMFLAGS_EXTRA.

# _src_pick <ext> [arg] -> seta REPLY com o caminho do fonte
_src_pick() {
    local ext=$1 arg=$2
    if [[ -z $arg ]]; then
        local files=(*.$ext(N.om))          # mais recente primeiro
        if (( ! $#files )); then
            print -u2 "nenhum arquivo .$ext encontrado"
            return 1
        fi
        (( $#files > 1 )) && print -u2 "→ usando $files[1] (mais recente de $#files)"
        REPLY=$files[1]
    else
        arg=${arg%.}                        # "prog." -> "prog"
        [[ $arg == *.$ext ]] || arg=$arg.$ext
        REPLY=$arg
    fi
    [[ -f $REPLY ]] || { print -u2 "arquivo não encontrado: $REPLY"; return 1; }
}

basm() {
    _src_pick asm "$1" || return 1
    local src=$REPLY out=${REPLY:r}
    nasm -g -F dwarf -f elf64 ${=NASMFLAGS_EXTRA} "$src" -o "$out.o" || return 1
    # se tiver "main" (usa libc: printf etc.), linka com gcc; senão _start com ld
    if grep -qE '^\s*global\s+(.*,\s*)?main\b' "$src"; then
        gcc -no-pie -g "$out.o" -o "$out" || return 1
    else
        ld "$out.o" -o "$out" || return 1
    fi
    rm -f "$out.o"
    BASM_OUT=${out:a}
}

rasm() {
    basm "$1" || return 1
    shift 2>/dev/null
    "$BASM_OUT" "$@"
    local rc=$?
    (( rc )) && print -u2 "[exit $rc]"
    return rc
}

bc() {
    _src_pick c "$1" || return 1
    local src=$REPLY out=${REPLY:r}
    gcc "$src" -o "$out" -std=c11 -Wall -Wextra -pedantic -g3 -O0 \
        -fsanitize=address,undefined -fno-omit-frame-pointer \
        ${=CFLAGS_EXTRA} -lm || return 1
    BC_OUT=${out:a}
}

rc() {
    bc "$1" || return 1
    shift 2>/dev/null
    "$BC_OUT" "$@"
    local rc=$?
    (( rc )) && print -u2 "[exit $rc]"
    return rc
}

# completion: só sugere arquivos .asm / .c
if (( $+functions[compdef] )); then
    compdef '_files -g "*.asm"' basm rasm
    compdef '_files -g "*.c"' bc rc
fi
