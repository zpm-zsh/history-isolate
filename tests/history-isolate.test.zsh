#!/usr/bin/env zsh

source ${0:A:h}/lib/harness.zsh
zmodload -F zsh/stat b:zstat

### entering and leaving
new_env
shell $H/p1 'echo before' 'history-isolate' 'echo in1' 'cd sub' 'echo in2' ' mem IN' 'cd ../../out' 'echo after' ' mem OUT'
assert_eq 'global file has no isolated commands' \
  'echo g1|echo g2|echo before|history-isolate|echo after|exit' "$(joined $ROOT/global)"
assert_eq 'isolated file has only its own commands' \
  'echo in1|cd sub|echo in2|cd ../../out' "$(joined $(iso_file $H/p1))"
assert_eq 'global history is available inside' \
  'echo g1|echo g2|echo before|history-isolate|echo in1|cd sub|echo in2' "$(mem_of IN)"
assert_eq 'isolated commands disappear after leaving' \
  'echo g1|echo g2|echo before|history-isolate|echo after' "$(mem_of OUT)"

### a new shell opened inside, closed inside
shell $H/p1/sub 'echo again' ' mem IN'
assert_has 'new shell inside reads the isolated history' 'echo after|exit|echo in1|cd sub|echo in2' "$(mem_of IN)"
assert_eq 'new shell inside writes to the isolated file' \
  'echo in1|cd sub|echo in2|cd ../../out|echo again|exit' "$(joined $(iso_file $H/p1))"
shell $H/p1 'echo x' 'cd ../out' ' mem OUT'
assert_has 'shell opened inside gets the global history back' 'echo g1|echo g2' "$(mem_of OUT)"

### similar names, several cd in one line, subshell
new_env
shell $H/p1 'history-isolate' 'cd ../p10' 'echo ten' 'cd ../p1; cd ../out' 'echo out' '(cd ../p1; true)' 'echo out2'
assert_eq 'p10 is not p1, passing through does not switch' \
  'echo g1|echo g2|history-isolate|echo ten|cd ../p1; cd ../out|echo out|(cd ../p1; true)|echo out2|exit' "$(joined $ROOT/global)"

### nested marks and moving between marks
new_env
shell $H/p1 'history-isolate' 'echo outer' 'cd sub' 'history-isolate' 'echo inner' 'cd ..' 'echo outer2' \
  'cd ../p2' 'history-isolate' 'echo two' 'cd ../p1/sub' 'echo inner2' ' mem IN'
assert_eq 'nearest mark wins (outer)' 'echo outer|cd sub|history-isolate|echo outer2|cd ../p2' "$(joined $(iso_file $H/p1))"
assert_eq 'nearest mark wins (inner)' 'echo inner|cd ..|echo inner2|exit' "$(joined $(iso_file $H/p1/sub))"
assert_eq 'moving between marks' 'echo two|cd ../p1/sub' "$(joined $(iso_file $H/p2))"
assert_has 'the mark being entered is in memory' 'echo inner|cd ..|echo inner2' "$(mem_of IN)"
assert_eq 'commands of other marks are not in memory' 0 $(( $(mem_of IN | grep -cE 'outer|two') ))

### off
new_env
shell $H/p1/sub 'cd ..' 'history-isolate' 'echo in' 'cd sub' 'history-isolate off' 'echo global' ' mem OFF' \
  'history-isolate off; print "status=$?"'
assert_has 'off names the parent mark' "'~/p1'" "$OUT"
assert_eq 'after off commands go to the global file' \
  'echo g1|echo g2|cd ..|history-isolate|echo global|history-isolate off; print "status=$?"|exit' "$(joined $ROOT/global)"
assert_eq 'after off isolated commands disappear' 'echo g1|echo g2|cd ..|history-isolate|echo global' "$(mem_of OFF)"
assert_has 'off without a mark fails' 'status=1' "$OUT"
shell $H/p1 'history-isolate' ' mem IN'
assert_has 'marking again brings the history back' 'echo in|cd sub|history-isolate off' "$(mem_of IN)"

### refusals
new_env
shell $H 'history-isolate; print "home=$?"' 'cd ..; history-isolate; print "parent=$?"' 'cd /; history-isolate; print "root=$?"' \
  "cd $H/p1" 'history-isolate nope; print "unknown=$?"' 'history-isolate; print "first=$?"' 'history-isolate; print "second=$?"'
for want in home=1 parent=1 root=1 unknown=1 first=0 second=1; do
  assert_has "status $want" $want "$OUT"
done
assert_eq 'only one mark was written' "$H/p1" "$(joined $ROOT/state/zsh/history-isolate/dirs)"
long=$H/${(l:120::a:)}/${(l:120::b:)}
command mkdir -p $long
shell $long 'history-isolate; print "long=$?"'
assert_has 'too long path is refused' 'long=1' "$OUT"

### list
new_env
shell $H/p1 'history-isolate list; print "empty=$?"' 'history-isolate' 'cd ../p2' 'history-isolate' 'history-isolate list'
assert_has 'list with no marks' 'empty=0' "$OUT"
assert_has 'list shows marks, * is the active one' $'  ~/p1\n* ~/p2' "$OUT"

### paths
new_env
odd="$H/a b%2F[x]*"
command mkdir -p $odd
command ln -s $odd $H/link
shell $odd 'history-isolate' 'echo odd' 'cd ../link' 'echo via-link' 'history-isolate off' 'echo global'
assert_eq 'special characters and symlinks' 'echo odd|cd ../link|echo via-link|history-isolate off' "$(joined "$(iso_file $odd)")"
assert_eq 'off removes a path with special characters' '' "$(joined $ROOT/state/zsh/history-isolate/dirs)"

### other history options
new_env
SETUP='unsetopt incappendhistory; setopt sharehistory'
shell $H/p1 'history-isolate' 'echo in' 'cd ../out' 'echo after' ' mem OUT'
assert_eq 'share_history: isolated file' 'echo in|cd ../out' "$(joined $(iso_file $H/p1) | sed 's/: [0-9]*:[0-9]*;//g')"
assert_eq 'share_history: memory' 'echo g1|echo g2|history-isolate|echo after' "$(mem_of OUT)"

new_env
SETUP='unsetopt incappendhistory'
shell $H/p1 'echo before' 'history-isolate' 'echo in' ' mem IN' 'cd ../out' 'echo after'
assert_eq 'no inc_append_history: global file' 'echo g1|echo g2|echo before|history-isolate|echo after|exit' "$(joined $ROOT/global)"
assert_eq 'no inc_append_history: isolated file' 'echo in|cd ../out' "$(joined $(iso_file $H/p1))"
assert_eq 'no inc_append_history: earlier commands are visible inside' \
  'echo g1|echo g2|echo before|history-isolate|echo in' "$(mem_of IN)"

new_env
SETUP='unsetopt incappendhistory; setopt extendedhistory'
shell $H/p1 'history-isolate' 'echo in' 'cd ../out'
lines=( ${(f)"$(<$(iso_file $H/p1))"} )
stamped=( ${(M)lines:#: <->:<->;*} )
assert_eq 'extended_history: timestamps are kept' 2 $#stamped

new_env
SETUP='SAVEHIST=5'
shell $H/p1 'history-isolate' 'echo '{1..15}
assert_eq 'SAVEHIST trims the isolated file with its own commands only' \
  'echo 12|echo 13|echo 14|echo 15|exit' "$(joined $(iso_file $H/p1))"
state=$ROOT/state/zsh/history-isolate
for file in $state $state/files $state/dirs $(iso_file $H/p1); do
  mode=( 8#777 )
  zstat -A mode +mode $file
  assert_eq "private: ${file:t}" 0 $(( mode[1] & 8#77 ))
done

### unusual shell options, sourcing twice, custom directory
new_env
SETUP="setopt ksharrays shwordsplit globsubst; HISTORY_ISOLATE_DIR='$ROOT/my dir'"
shell $H/p1 'history-isolate' "source $PLUGIN_DIR/history-isolate.plugin.zsh" 'echo in' 'cd ../out' 'echo after' ' mem OUT'
assert_eq 'custom directory' "$H/p1" "$(joined "$ROOT/my dir/dirs")"
assert_eq 'memory is restored after sourcing twice' 'echo g1|echo g2|history-isolate|echo after' "$(mem_of OUT)"

### unwritable isolated file
if (( EUID )); then
  new_env
  shell $H/p1 'history-isolate'
  command chmod 400 "$(iso_file $H/p1)"
  shell $H/p1 'echo works'
  assert_has 'unwritable file is reported' 'history-isolate: cannot write' "$OUT"
  assert_has 'unwritable file: history stays global' 'echo works' "$(joined $ROOT/global)"
fi

harness_finish
