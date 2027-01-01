# Terminal Cheatsheet

Alacritty and Ghostty run **tmux** and translate `Cmd` shortcuts into the tmux prefix
(`Ctrl+\`) plus a tmux command. Rex implements the same shortcuts directly
through Rex actions.

## App & Sessions

- ``Cmd+` `` - Alacritty/Ghostty: cycle OS windows (macOS)
- `Cmd+Shift+B` - switch from Alacritty or Ghostty to Rex, or from Rex to Alacritty
- `Cmd+Esc` - Rex only: toggle the global quick terminal
- `Cmd+N` - open the local session picker
- `Cmd+Shift+N` - open the all-host session picker in a new window; select an
  existing session or type a new name to create one
- `Cmd+Shift+[` / `Cmd+Shift+]` - unbound
- `Cmd+Q` - Alacritty/Ghostty: detach from the tmux session; Rex: close the OS window

## Font Size

- `Cmd+0` - reset
- `Cmd+=` / `Cmd++` - increase
- `Cmd+-` - decrease

## Tabs

- `Cmd+T` - new tab with the default shell
- `Cmd+Shift+T` - open the command picker in a new tab
- `Cmd+[` / `Cmd+]` - previous/next tab
- `Cmd+1`..`Cmd+9` - focus tab 1-9
- `Cmd+Alt+1`..`Cmd+Alt+9` - move the current pane to tab 1-9
- `Cmd+Shift+W` - close the tab

## Panes

- `Cmd+D` - split right
- `Cmd+Shift+D` - split down
- `Cmd+W` - close the current pane
- `Cmd+H/J/K/L` - focus left/down/up/right
- `Cmd+Shift+H/J/K/L` - resize left/down/up/right
- `Cmd+Alt+H/J/K/L` - move the pane left/down/up/right
- `Cmd+B` - return to the last active pane
- `Cmd+Return` / `Cmd+Shift+Return` - toggle pane zoom

## Shell History

- `Cmd+Up` / `Cmd+Down` - select the previous/next command
- `Cmd+Shift+Up` / `Cmd+Shift+Down` - select the previous/next command output
- `Ctrl+Cmd+Up` / `Ctrl+Cmd+Down` - Rex only fallback for repeating output
  selection while copy mode is active

## Find & Go To

- `Cmd+F` - search forward in terminal scrollback
- `Cmd+Shift+F` - search backward in terminal scrollback
- `Cmd+G` - grep files and open a selected result in Vim
- `Cmd+Shift+G` - open the pane/session picker

## Menus & Commands

- `Cmd+R` - project menu: build/run/test commands for the current project,
  opening the result in the right pane
- `Cmd+Shift+R` - pick from the full project command list
- `Cmd+P` - apps menu: Copilot, Btop, Lazygit, or Yue (plus Clock in tmux)
- `Cmd+Shift+P` - pick a general command and open it in the right pane
- `Cmd+X` - Alacritty/Ghostty: tmux pane/tab menu; Rex: command palette
- `Cmd+Shift+X` - close all other panes in the tab
- `Cmd+Alt+T` - translate the selection between English and Chinese and speak
  it; with nothing selected, translate the clipboard

The general command picker (`tmux-commands`) lists DSH groups, SSH hosts and
the space-separated names from `@COMMANDS`. For example, add
`set-option -g @COMMANDS "vim top"` to `~/.tmux.conf.local`.

When the list is empty, the picker shows saved history, newest first.
It uses Fish history when `$SHELL` is Fish and otherwise reads the exported
`HISTFILE` or `~/.bash_history`. A popup cannot see commands still in another
shell's memory. In Bash, run `history -a` to append them before opening it.
The picker expects single-line commands.

Use `tmux-commands --history` to browse history even with a configured list.
Running the picker directly prints the selection. The tab and split shortcuts
run it after you press Enter, even when only one item matches. Esc cancels.

## Vim

- `Cmd+S` - save (`:w`)
- `Cmd+Shift+S` - save all (`:wa`)

## Rex Only

- `Cmd+C` / `Cmd+V` - copy/paste
- `Cmd+PageUp` / `Cmd+PageDown` - scroll one page
- `Cmd+Home` / `Cmd+End` - scroll to the top/bottom
- `Cmd+.` - show activity across local and remote hosts
- `Cmd+Shift+1`..`Cmd+Shift+9` - focus agent 1-9 from the activity list, including remote hosts
- `Cmd+Left/Right` - focus left/right
- `Cmd+Shift+Left/Right` - resize left/right
