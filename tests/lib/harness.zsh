# Runs scenarios in a real interactive zsh on temporary files.

typeset -g PLUGIN_DIR=${0:A:h:h:h}
typeset -gi PASSED=0 FAILED=0
typeset -g ROOT H OUT SETUP
typeset -ga ROOTS

new_env() {
  ROOT=$(mktemp -d)
  ROOT=${ROOT:A}
  ROOTS+=( $ROOT )
  H=$ROOT/home
  SETUP=''
  command mkdir -p $H/p1/sub $H/p10 $H/p2 $H/out $ROOT/zdot
  print -l 'echo g1' 'echo g2' >| $ROOT/global
}

# shell <start-dir> <line>...   feeds the lines to a new shell, output in $OUT
shell() {
  local start=$1
  shift
  {
    print -r -- "HISTFILE=$ROOT/global HISTSIZE=10000 SAVEHIST=10000 PS1='' PS2=''"
    print -r -- 'setopt appendhistory incappendhistory histignoredups histignorespace histsavenodups'
    print -r -- 'unsetopt zle promptsp promptcr clobber extendedhistory'
    print -r -- 'mem() { print -r -- "$1<<"; fc -ln 1; print -r -- ">>$1" }'
    print -r -- "$SETUP"
    print -r -- "source $PLUGIN_DIR/history-isolate.plugin.zsh"
  } >| $ROOT/zdot/.zshrc
  OUT=$(
    builtin cd -- $start &&
    print -rl -- "$@" exit |
    env -u PMSPEC -u HISTORY_ISOLATE_DIR -u NO_COLOR \
      HOME=$H ZDOTDIR=$ROOT/zdot XDG_STATE_HOME=$ROOT/state zsh -d -i 2>&1
  )
}

# What "mem <tag>" printed, one line, joined with |
mem_of() {
  local text=${OUT##*$1'<<'$'\n'}
  text=${text%%$'\n''>>'$1*}
  print -r -- ${(j:|:)${(f)text}}
}

joined() {
  [[ -r $1 ]] || { print -r -- '(no file)'; return }
  print -r -- ${(j:|:)${(f)"$(<$1)"}}
}

iso_file() {
  print -r -- $ROOT/state/zsh/history-isolate/files/${${1//\%/%25}//\//%2F}
}

assert_eq() {
  if [[ "$2" == "$3" ]]; then
    (( ++PASSED ))
    print -r -- "PASS  $1"
  else
    (( ++FAILED ))
    print -r -- "FAIL  $1"
    print -r -- "        want: $2"
    print -r -- "        got:  $3"
  fi
}

assert_has() {
  if [[ "$3" == *"$2"* ]]; then
    (( ++PASSED ))
    print -r -- "PASS  $1"
  else
    (( ++FAILED ))
    print -r -- "FAIL  $1"
    print -r -- "        want part: $2"
    print -r -- "        got:       $3"
  fi
}

harness_finish() {
  local dir
  for dir in $ROOTS; do
    command chmod -R u+rwX $dir
    command rm -rf $dir
  done
  print -r -- "PASS=$PASSED FAIL=$FAILED"
  (( FAILED == 0 ))
}
