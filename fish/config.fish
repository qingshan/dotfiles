# greeting
set -g fish_greeting

# Exit early for non-interactive shells
if not status is-interactive
  return
end

# env
set -gx DOTFILES_PATH ~/.dotfiles
set -gx NOTES_PATH ~/Documents/Notes
set -gx BOOKS_PATH ~/Public/Books
set -gx MOVIES_PATH ~/Public/Movies

# quick jump projects (unexported: an inherited CDPATH makes `cd` in bash
# scripts print paths and jump to the wrong directory)
set -gu CDPATH . ~/work ~/code

# docker
set -gx DOCKER (if command -q container; echo "container"; else; echo "docker"; end)

# starship
if command -q starship
  starship init fish | source
end

# zoxide
if command -q zoxide
  zoxide init fish | source
end

# mise (manages node, python, go)
if command -q mise
  mise activate fish | source
end

# worktrunk (git worktree manager; needs the wrapper to cd the shell)
if command -q wt
  wt config shell init fish | source
end

# lazygit
if command -q lazygit
  abbr --add lg 'lazygit'
end

# bat
if command -q bat
  alias cat 'bat --style=plain --paging=never'
end

# lsd
if command -q lsd
  alias ll='lsd --group-dirs first -Al'
  alias lt='lsd --group-dirs last -A --tree'
end

# Use GNU find, grep, sed, sort, and xargs if on a Mac
if test (uname) = "Darwin"
  if command -q gfind &>/dev/null
    alias find=gfind
  end
  if command -q gsed &>/dev/null
    alias xsed=gsed
  end
  if command -q gsort &>/dev/null
    alias sort=gsort
  end
  if command -q gxargs &>/dev/null
    alias xargs=gxargs
  end
end

# pdsh
if command -q pdsh
  set -gx PDSH_RCMD_TYPE ssh
end

# aliases
alias chmox='chmod +x'

alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'

alias ql='qlmanage -p 2>/dev/null'
alias sucs='sort | uniq -c | sort -n'

# apps
if not command -q tailscale; and test -d /Applications/Tailscale.app
  alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
  tailscale completion fish | source
end

# rsync
alias ash="autossh -M 0 -q"
alias rcp='rsync -vhra --include="**.gitignore" --exclude="/.git" --filter=":- .gitignore" --delete-after'
alias rscp='rsync --archive --compress-level=3 --copy-links --partial --inplace --progress --rsh=ssh -r'
alias rcpl='rsync --compress --verbose --human-readable --partial --progress'

# yt-dlp
alias ytdl='yt-dlp --sleep-requests 5 --sleep-interval 10 --sleep-subtitles 60 --write-auto-sub --sub-lang en --convert-subs=srt'
alias ytsrt='yt-dlp --sleep-requests 5 --sleep-interval 10 --sleep-subtitles 60 --write-auto-sub --sub-lang en --convert-subs=srt --skip-download'

# cd
abbr --add cdc 'cd ~/code'
abbr --add cdw 'cd ~/work'
abbr --add cdd 'cd ~/Downloads'
abbr --add cdp 'cd ~/Public'
abbr --add cdf 'cd ~/.dotfiles'
abbr --add cdh 'cd ~'
abbr --add cdn 'cd ~/Documents/Notes'

# directory
abbr --add rmr 'rm -rf'

# ripgrep
abbr --add rgi 'rg -i'
abbr --add rgf 'rg --files'
abbr --add rgh 'rg --hidden'
abbr --add rgn 'rg --no-ignore'
abbr --add rgc 'rg --count'
abbr --add rgl 'rg -l'
abbr --add rgp 'rg --pretty'

# find file
abbr --add ff 'find . -name'
abbr --add fdf 'fd -t f'
abbr --add fdd 'fd -t d'
abbr --add fdh 'fd -H'
abbr --add fdi 'fd -I'
abbr --add fde 'fd -e'
abbr --add fdx 'fd -t x'

# git
abbr --add g 'git'
abbr --add ga 'git add'
abbr --add gaa 'git add -A'
abbr --add gc 'git commit'
abbr --add gcm 'git commit -m'
abbr --add gcam 'git commit --amend -m'
abbr --add gb 'git branch'
abbr --add gbc 'git branch --show-current'
abbr --add gbd 'git branch -d'
abbr --add gbD 'git branch -D'
abbr --add gs 'git status'
abbr --add gl 'git log --oneline --graph --decorate'
abbr --add gcl 'git clone'
abbr --add gd 'git diff'
abbr --add gds 'git diff --staged'
abbr --add gdw 'git diff -w'
abbr --add gdsw 'git diff -w --staged'
abbr --add grm 'git rm'
abbr --add grmc 'git rm --cached'
abbr --add gpu 'git push -u'
abbr --add gpd 'git push -d origin'
abbr --add gpc 'git push origin (git branch --show-current)'
abbr --add gpf 'git push --force-with-lease'
abbr --add gpt 'git push --tags'
abbr --add gpsu 'git push --set-upstream origin (git branch --show-current)'
abbr --add gsw 'git switch'
abbr --add gsb 'git switch -c'
abbr --add gr 'git restore'
abbr --add grs 'git restore --staged'
abbr --add gwt 'git worktree'
abbr --add gf 'git pull'
abbr --add gfa 'git fetch --all --prune'
abbr --add gfo 'git fetch origin'
abbr --add grb 'git rebase'
abbr --add grba 'git rebase --abort'
abbr --add grbc 'git rebase --continue'
abbr --add grbd 'git rebase develop'
abbr --add grbi 'git rebase -i'
abbr --add grbo 'git rebase --onto'
abbr --add grbs 'git rebase --skip'

# pr
abbr --add prl 'gh pr list'
abbr --add prv 'gh pr view --web'
abbr --add pra 'gh pr review --approve --body "LGTM"'

# gh
abbr --add ghl 'BROWSER=none gh auth login'

# brew
abbr --add bi 'brew install'
abbr --add bic 'brew install --cask'
abbr --add bo 'brew outdated'
abbr --add bog 'brew outdated --greedy --verbose'
abbr --add bu 'brew upgrade --no-ask'

# config
abbr --add sf 'source ~/.config/fish/config.fish'
abbr --add st 'tmux source ~/.config/tmux/tmux.conf'

# vim
abbr --add v 'vim (fd --type f --hidden --follow --exclude .git | fzf --reverse)'
abbr --add va 'vim ~/.config/alacritty/alacritty.toml'
abbr --add vb 'vim ~/.dotfiles/macos/Brewfile'
abbr --add vf 'vim ~/.config/fish/config.fish'
abbr --add vg 'vim ~/.config/ghostty/config.ghostty'
abbr --add vr 'vim ~/.config/rex/init.lua'
abbr --add vm 'vim ~/.config/mise/config.toml'
abbr --add vs 'vim ~/.ssh/config'
abbr --add vt 'vim ~/.config/tmux/tmux.conf'
abbr --add vv 'vim ~/.vimrc'
abbr --add vz 'vim ~/.config/zed/settings.json'
abbr --add vpc 'vim +PlugClean'
abbr --add vpi 'vim +PlugInstall'
abbr --add vpu 'vim +PlugUpdate'

# ssh
abbr --add sci 'ssh-copy-id'

function keygen -a name
  ssh-keygen -t ed25519 -C (whoami)@(hostname) -N "" -f ~/.ssh/{$name}_ed25519
end

function rssh -a server
  echo "$argv[2..]" | ssh $server
end

# tmux sessions
abbr --add tsa 'tmux-sessions algorithms'
abbr --add tsd 'tmux-sessions dotfiles'
abbr --add tsm 'tmux-sessions main'
abbr --add tsn 'tmux-sessions notes'
abbr --add tsp 'tmux-sessions projects'

# obsidian
if command -q obsidian
  # journal
  abbr --add oj 'obsidian daily'
  abbr --add ojr 'obsidian daily:read'
  abbr --add oja --set-cursor 'obsidian daily:append content="%"'
  abbr --add ojt --set-cursor 'obsidian daily:append content="- [ ] %"'
  # new note
  abbr --add oin --set-cursor 'obsidian create path="Inbox/%.md" open'
  abbr --add onn --set-cursor 'obsidian create path="%.md" open'
  # find and open
  abbr --add oe 'obsidian open path=(obsidian files ext=md | fzf)'
  abbr --add oo 'obsidian open path=(obsidian recents | fzf)'
  abbr --add ol 'obsidian open path=(obsidian recents | head -1)'
  abbr --add os --set-cursor 'obsidian search:context query="%"'
  # tasks
  abbr --add ot 'obsidian tasks todo verbose'
end

# rex
if command -q rex
  abbr --add xs 'tmux-sessions'
  # run a command in a new tab or split
  abbr --add xt 'rex run --'
  abbr --add xv 'rex split --'
  abbr --add xw 'rex split --split=below --ratio 30 --focus=false --keep-open --'
  # open the pane's screen and scrollback in vim
  abbr --add xe 'rex capture --trim | vim -'
end

if command -q tailscale
  # Tailscale
  abbr --add tsup 'sudo tailscale up'
  abbr --add tsdown 'sudo tailscale down'
  abbr --add tsst 'tailscale status'
end

# mise
abbr --add mr 'mise run'
abbr --add mrb 'mise run build'
abbr --add mrt 'mise run test'
abbr --add mrc 'mise run clean'
abbr --add mus 'mise self-update -y'
abbr --add mut 'mise upgrade'
abbr --add mo 'mise outdated'
abbr --add mda 'mise dotfiles apply'

# just
if command -q just
  abbr --add jb 'just build'
  abbr --add jr 'just run'
  abbr --add jt 'just test'
end

# rust
abbr --add ca 'cargo add'
abbr --add cb 'cargo build'
abbr --add cba 'cargo build --all-targets'
abbr --add cbe 'cargo build --example'
abbr --add cbr 'cargo build --release'
abbr --add cr 'cargo run'
abbr --add cre 'cargo run --example'
abbr --add crr 'cargo run --release'
abbr --add ct 'cargo test'
abbr --add cta 'cargo test --all-targets'
abbr --add ctt 'cargo test --test'
abbr --add ch 'cargo check'
abbr --add ci 'cargo install'
abbr --add cl 'cargo clippy'
abbr --add cs 'cargo search'
abbr --add cw 'cargo watch -x "run"'
abbr --add cdoc 'cargo doc'

# Docker
if command -q docker
  abbr --add dc 'docker container'
  abbr --add dce 'docker container exec -i -t'
  abbr --add dcr 'docker container run'
  abbr --add dcrn 'docker container run -i -t --name'
  abbr --add dcri 'docker container run -i -t --rm'
  abbr --add dcrm 'docker container rm -f'
  abbr --add dcpr 'docker container prune'

  abbr --add di 'docker image'
  abbr --add dils 'docker image ls'
  abbr --add dcps 'docker container ps'
  abbr --add dirm 'docker image rm'
  abbr --add dit 'docker image tag'

  abbr --add deit 'docker exec -it'
  abbr --add dka 'docker kill (docker ps -q)'
  abbr --add dil 'docker image list'
  abbr --add dip 'docker image prune'
  abbr --add dipa 'docker image prune -a'

  # compose
  abbr --add dcd 'docker compose down'
  abbr --add dck 'docker compose kill'
  abbr --add dcl 'docker compose logs'
  abbr --add dclf 'docker compose logs -f'
  abbr --add dclft 'docker compose logs -f --tail'
  abbr --add dclt 'docker compose logs --tail'
  abbr --add dcS 'docker compose stop'
  abbr --add dcs 'docker compose start'
  abbr --add dcu 'docker compose up'
  abbr --add dcud 'docker compose up -d'
  abbr --add dcuf --set-cursor 'docker compose -f % up'
end

# Worktrunk
if command -v wt &> /dev/null
  function wtc -a base name -d "Create worktree from base branch"
    git fetch origin
    wt switch --create $name --base origin/$base
  end
  function wtpr -a pr -d "Create worktree from PR (number or URL; picker if omitted)"
    if test -z "$pr"
      wt switch -prs
      return
    end
    string match -qr '^\d+$' -- $pr; and set pr pr:$pr
    git fetch origin
    wt switch $pr
  end
  function wtu -d "Update worktree"
    git pull --ff-only origin || return 1
    wt step rebase
  end
  function wts
    set -l worktree (wt list --format json | jq -r -S ".items[].branch" | sort | fzf --prompt "switch worktree > ")
    wt switch "$worktree"
  end
  function wtr -a name -d "Remove worktree and its branch (default: current)"
    if test -z "$name"
      wt remove --force --force-delete
    else
      wt remove --force --force-delete $name
    end
  end
  function wtl -d "List worktrees"
    wt list
  end
  function wtbase -a base -d "Update worktree base"
     git remote set-head origin $base
     git symbolic-ref -q --short refs/remotes/origin/HEAD
  end
end

# AI
abbr --add ycc 'claude --dangerously-skip-permissions'
abbr --add ycx 'codex --yolo'
abbr --add ycp 'copilot --yolo'
abbr --add ygb 'grok --yolo'

# make directory and cd
function mkcd
  mkdir -p $argv; and cd $argv
end

# copy with auto make directory
function mkcp
  set -l target_dir (dirname $argv[-1])
  if test ! -d $target_dir
    mkdir -p $target_dir
  end
  cp -r $argv
end

# move with auto make directory
function mkmv
  if not test -d $argv[-1]
    mkdir -p $argv[-1]
  end
  mv $argv[1..-2] $argv[-1]
end

# ports
function ports -a port
  if test -n "$port"
    sudo lsof -iTCP:$port -sTCP:LISTEN -n -P
  else
    sudo lsof -iTCP -sTCP:LISTEN -n -P
  end
end

# fd
if command -v fd &> /dev/null
  set -gx FD_OPTIONS "--hidden --follow --exclude .git --exclude node_modules --exclude .cache"
end

# fzf
if command -v fzf &> /dev/null
  set -gx FZF_DEFAULT_OPTS '--layout=reverse --info=inline-right --height "80%" --select-1 --exit-0'
  if command -v bat &> /dev/null
    set -gx FZF_PREVIEW_FILE '--ansi --preview-window "right:60%" --preview "bat --color=always --style=header,grid "'
  end
  if command -v fd &> /dev/null
    set -gx  FZF_DEFAULT_COMMAND 'fd --hidden --follow --exclude .git --type f'
  end
  fzf --fish | source
end

# local config.
if test -f ~/.config.fish.local
  source ~/.config.fish.local
end
