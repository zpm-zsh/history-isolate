#!/usr/bin/env zsh

# Standarized $0 handling, following:
# https://z-shell.github.io/zsh-plugin-assessor/Zsh-Plugin-Standard
0="${${ZERO:-${0:#$ZSH_ARGZERO}}:-${(%):-%N}}"
0="${${(M)0:#/*}:-$PWD/$0}"

if (( $+functions[zpm] )); then
  zpm load zpm-zsh/colors
fi

# An exported PMSPEC may come from a parent shell, so check fpath itself
if [[ -z ${fpath[(r)${0:h}/functions]} ]] {
  fpath+=( "${0:h}/functions" )
}

: ${HISTORY_ISOLATE_DIR:="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history-isolate"}

# No values here: sourcing the plugin again must not forget the active directory
typeset -g _history_isolate_pwd   # $PWD at the last check
typeset -g _history_isolate_root  # marked directory whose history is active

autoload -Uz history-isolate @history_isolate_root @history_isolate_file @history_isolate_sync

# precmd, not chpwd: "cd a; cd b" and functions that cd must not reload history.
# Not at load time either: zsh reads $HISTFILE only after .zshrc.
autoload -Uz add-zsh-hook
add-zsh-hook precmd @history_isolate_sync
