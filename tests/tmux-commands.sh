#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
export HOME="$home" SHELL=/bin/bash
unset HISTFILE commands_list pick_mode

# Capture the picker input and options without opening a popup.
tmux() {
  [[ "$*" == "show-options -g -v @COMMANDS" && -n ${commands_list:-} ]] || return 1
  printf '%s\n' "$commands_list"
}
fzf() {
  printf '%s\n' "$@" > "$HOME/options"
  case ${pick_mode:-} in
    cancel) return 130 ;;
    first) head -n 1 ;;
    *) cat ;;
  esac
}
export -f tmux fzf

check() {
  printf '%s' "$1" > "$HOME/expected"
  shift
  bash bin/tmux-commands "$@" > "$HOME/actual"
  diff -u "$HOME/expected" "$HOME/actual"
}

printf '%s\n' 'git status' '' 'echo "two words"' 'git status' > "$HOME/.bash_history"
check $'git status\necho "two words"\n'
grep -Fxq '+1' "$HOME/options"

export HISTFILE=
check ''
export HISTFILE="$HOME/custom history"
check ''
: > "$HISTFILE"
check ''
printf '%s\n' 'echo single' > "$HISTFILE"
check $'echo single\n'
grep -Fxq '+1' "$HOME/options"
printf '%s\n' '#1600000000' 'cat <<EOF' 'not a command' 'EOF' \
  '#1600000001' 'echo single' > "$HISTFILE"
check $'echo single\n'

printf '%s\n' 'set-option -g @COMMANDS vim' > "$HOME/.tmux.conf.local"
check $'vim\n'
printf '%s\n' '  set-option -g @COMMANDS "vim  top" # shortcuts' > "$HOME/.tmux.conf.local"
check $'vim\ntop\n'
mkdir -p "$HOME/.ssh" "$HOME/.dsh/group"
printf '%s\n' 'Host example' > "$HOME/.ssh/config"
touch "$HOME/.dsh/group/test"
export commands_list='ls pwd'
check $'tmux-cssh test\nssh example\nls\npwd\n'
check $'echo single\n' --history

# Capture the launcher's arguments. Selecting from history must keep the
# complete line intact without running it in the picker.
printf '%s\n' 'echo "two words" | wc -c' > "$HISTFILE"
check $'<bash>\n<-c>\n<echo "two words" | wc -c>\n' --history -- printf '<%s>\n'
export pick_mode=first
check $'<tmux-cssh>\n<test>\n' -- printf '<%s>\n'
export pick_mode=cancel
rc=0
bash bin/tmux-commands --history -- printf 'unexpected' > "$HOME/cancel" || rc=$?
[[ $rc == 130 && ! -s "$HOME/cancel" ]]

if command -v fish >/dev/null; then
  unset pick_mode fish_private_mode fish_history
  export SHELL=fish XDG_DATA_HOME="$HOME/data" XDG_CONFIG_HOME="$HOME/config"
  mkdir -p "$XDG_DATA_HOME/fish"
  printf '%s\n' '- cmd: echo one' '  when: 1600000000' \
    '- cmd: echo first\necho second' '  when: 1600000001' > "$XDG_DATA_HOME/fish/fish_history"
  check $'<fish>\n<-c>\n<echo one>\n' --history -- printf '<%s>\n'
  export fish_private_mode=1
  check '' --history
fi
