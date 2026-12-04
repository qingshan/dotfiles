-- Rex configuration, the successor of ghostty/config + herdr/config.toml.
-- Behaves like alacritty/alacritty.toml (the reference for key bindings), which
-- sends the multiplexer prefix; Rex acts on Cmd combos directly, so every
-- binding below maps straight to an action.
-- Rex terms: tmux/herdr session = session, window/tab = tab, pane = pane.
-- Keys are written unshifted (Cmd+Shift+1, not Cmd+!).
-- See docs/terminal_cheatsheet.md for the full list.

local terminal = "com.superlogical.terminal"

-- Ghostty's `keybind = clear` dropped all defaults; Rex keeps its own
-- defaults, so every key below replaces whatever Rex binds to it.

-- app
rex.bind("cmd+escape", "client.quick_terminal.toggle")
rex.bind("cmd+shift+b", "open_alacritty")

-- font size
rex.bind("cmd+=", "client.font.increase")
rex.bind("cmd+shift+=", "client.font.increase")
rex.bind("cmd+-", "client.font.decrease")
rex.bind("cmd+0", "client.font.reset")

-- sessions
rex.bind("cmd+n", "session.switch")
rex.bind("cmd+shift+n", "all_sessions")
rex.bind("cmd+shift+[", "session.previous")
rex.bind("cmd+shift+]", "session.next")
rex.bind("cmd+q", "client.window.close")
for i = 1, 9 do
  rex.bind("cmd+shift+" .. i, "goto_session", { index = i })
end

-- tabs
rex.bind("cmd+[", "client.tab.previous")
rex.bind("cmd+]", "client.tab.next")
for i = 1, 9 do
  rex.bind("cmd+" .. i, "client.tab.goto", { index = i })
end
rex.bind("cmd+t", "client.tab.new")
rex.bind("cmd+shift+w", "client.tab.close")
for i = 1, 9 do
  rex.bind("cmd+alt+" .. i, "move_pane_to_tab", { index = i })
end

-- panes
rex.bind("cmd+d", "pane.split", { direction = "right" })
rex.bind("cmd+shift+d", "pane.split", { direction = "down" })
rex.bind("cmd+w", "pane.close")
rex.bind("cmd+b", "client.navigate.back")
rex.bind("cmd+enter", "pane.zoom")
rex.bind("cmd+shift+enter", "pane.zoom")
rex.bind("cmd+shift+x", "pane.close_others")
rex.bind("cmd+x", "client.palette.toggle")

local directions = {
  { key = "h", direction = "left" },
  { key = "j", direction = "down" },
  { key = "k", direction = "up" },
  { key = "l", direction = "right" },
}
for _, d in ipairs(directions) do
  local keys = { d.key }
  -- Cmd+Up/Down (+Shift) select commands/outputs instead of focusing/resizing
  if d.direction == "left" or d.direction == "right" then
    table.insert(keys, d.direction)
  end
  for _, key in ipairs(keys) do
    rex.bind("cmd+" .. key, "pane.focus", { direction = d.direction })
    rex.bind("cmd+shift+" .. key, "pane.resize", { direction = d.direction })
  end
  rex.bind("cmd+alt+" .. d.key, "pane.move", { direction = d.direction })
  rex.bind("cmd+alt+" .. d.direction, "pane.move", { direction = d.direction })
end

-- clipboard
rex.bind("cmd+c", "pane.copy")
rex.bind("cmd+v", "pane.paste")

-- scrollback
rex.bind("cmd+pageup", "client.scroll.page_up")
rex.bind("cmd+pagedown", "client.scroll.page_down")
rex.bind("cmd+home", "client.scroll.top")
rex.bind("cmd+end", "client.scroll.bottom")

-- select the previous/next command (or its output) in copy mode, like tmux's
-- Alt+Up/Down and Alt+Shift+Up/Down (see the prompt helpers below)
rex.bind("cmd+up", "select_command", { direction = "up" })
rex.bind("cmd+down", "select_command", { direction = "down" })
-- Copy mode has built-in shift+cmd+up/down ("extend selection to the
-- top/bottom") that win over bindings, so those only work for the first press.
-- ctrl+cmd+up/down repeat reliably while a selection is active.
rex.bind("cmd+shift+up", "select_output", { direction = "up" })
rex.bind("cmd+shift+down", "select_output", { direction = "down" })
rex.bind("ctrl+cmd+up", "select_output", { direction = "up" })
rex.bind("ctrl+cmd+down", "select_output", { direction = "down" })

-- find and go to
rex.bind("cmd+f", "find_forward")
rex.bind("cmd+shift+f", "find_backward")
rex.bind("cmd+g", "grep_files")
rex.bind("cmd+shift+g", "pane.go_to")

-- popups and menus
rex.bind("cmd+shift+t", "pick_command")
rex.bind("cmd+r", "project_menu")
rex.bind("cmd+shift+r", "project_commands")
rex.bind("cmd+p", "apps_menu")
rex.bind("cmd+shift+p", "pick_command_right")

-- vim
rex.bind("cmd+s", "vim_save")
rex.bind("cmd+shift+s", "vim_save_all")

-- helpers

-- The terminal's reported directory is a file:// URL when set by OSC 7.
local function pane_directory(block_id)
  local reply = rex.block.call(terminal, "pwd", { block_id = block_id })
  local pwd = reply and reply.pwd
  if pwd == nil or pwd == "" then
    return nil
  end
  pwd = pwd:gsub("^file://[^/]*", "")
  return (pwd:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

-- Runs a shell command in a floating pane over the focused pane. The command
-- sees the underlying pane as REX_TARGET_BLOCK (REX_BLOCK is the popup).
local function popup(ctx, command)
  local options = {
    command = { "env", "REX_TARGET_BLOCK=" .. (ctx.block_id or ""), "bash", "-lc", command },
    shell = "none",
  }
  if ctx.block_id then
    options.cwd = pane_directory(ctx.block_id)
  end
  local _, err = rex.session.new_layer{
    bounds = { 0.1, 0.1, 0.8, 0.8 },
    focus = true,
    layout = rex.layout.block{ flavor = terminal .. ".shell", options = options },
  }
  if err ~= nil then
    error(err, 0)
  end
end

local function write_to_pane(ctx, data)
  local _, err = rex.block.call(terminal, "write", { block_id = ctx.block_id, data = data })
  if err ~= nil then
    error(err, 0)
  end
end

-- Command/output selection. Rex has no prompt-aware copy mode, so command lines
-- are found in the pane text: starship's prompt ends with a symbol followed by
-- a no-break space (starship.toml [character]), and the line above it is the
-- info line. Copy mode starts at the terminal cursor, which sits on the last
-- text line (the live prompt), so every target is a number of rows above it.
local NBSP = "\194\160"
local selections = {} -- block_id -> { index, rows, at } of the last selection
local SELECTION_TTL = 10

local function is_command_line(line)
  return line:find("^[\1-\127]" .. NBSP) ~= nil
    or line:find("^[\194-\244][\128-\191]*" .. NBSP) ~= nil
end

local function pane_lines(block_id)
  local reply, err = rex.block.call(terminal, "format", {
    block_id = block_id,
    format = "text",
    trim = true,
  })
  if err ~= nil then
    error(err, 0)
  end
  local lines = {}
  for line in ((reply.content or "") .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line
  end
  while #lines > 0 and lines[#lines] == "" do
    lines[#lines] = nil
  end
  return lines
end

local function queue_move(to, count)
  if count == nil or count > 0 then
    rex.client.queue("pane.copy_mode.move", { to = to, count = count })
  end
end

-- what: "command" or "output"; direction: "up" (older) or "down" (newer)
local function select_prompt(ctx, what, direction)
  local lines = pane_lines(ctx.block_id)
  local anchor = #lines
  local commands = {}
  for row, line in ipairs(lines) do
    if is_command_line(line) and row ~= anchor then
      commands[#commands + 1] = row
    end
  end
  if #commands == 0 then
    return
  end

  local last = selections[ctx.block_id]
  local fresh = last ~= nil and last.rows == anchor and os.time() - last.at < SELECTION_TTL
  local index
  if fresh then
    index = direction == "up" and last.index - 1 or last.index + 1
    index = math.max(1, math.min(#commands, index))
  else
    index = #commands
  end
  selections[ctx.block_id] = { index = index, rows = anchor, at = os.time() }

  local first, finish
  if what == "command" then
    first, finish = commands[index], commands[index]
  else
    -- from the line after the command up to the next prompt's info line,
    -- without the blank line starship prints before it
    first = commands[index] + 1
    finish = (commands[index + 1] or anchor) - 2
    while finish >= first and lines[finish] == "" do
      finish = finish - 1
    end
    if finish < first then
      return
    end
  end

  -- Rex can't tell whether copy mode is active, and both exit and enter fail
  -- in the wrong state, so assume it is while the last selection is recent
  if fresh then
    rex.client.queue("pane.copy_mode.exit")
  end
  rex.client.queue("pane.copy_mode.enter")
  queue_move("up", anchor - first)
  queue_move("line_start")
  if what == "command" then
    queue_move("right", 2) -- symbol + no-break space
  end
  rex.client.queue("pane.copy_mode.select", { mode = "char" })
  queue_move("down", finish - first)
  queue_move("line_end")
end

-- actions

rex.action{
  name = "open_alacritty",
  title = "Open Alacritty",
  run = function()
    rex.exec({ "/usr/bin/open", "-a", "Alacritty" })
  end,
}

-- tmux-sessions all: sessions across servers in a new window.
rex.action{
  name = "all_sessions",
  title = "All Sessions in New Window",
  run = function()
    rex.client.queue("client.window.new")
    rex.client.queue("session.switch")
  end,
}

-- tmux-style goto: jump to the nth session.
rex.action{
  name = "goto_session",
  title = "Go to Session by Number",
  args = { index = "integer" },
  run = function(_, args)
    local list, err = rex.call("session.list")
    if err ~= nil then
      error(err, 0)
    end
    local session = (list.sessions or {})[args.index]
    if session ~= nil then
      rex.client.queue("session.select", { session_id = session.session_id })
    end
  end,
}

-- tmux join-pane -t :N
rex.action{
  name = "move_pane_to_tab",
  title = "Move Pane to Tab by Number",
  args = { index = "integer" },
  run = function(ctx, args)
    local view, err = rex.session.view{}
    if err ~= nil then
      error(err, 0)
    end
    local window = (view.windows or {})[args.index]
    if window == nil or window.focused_block_id == nil or ctx.block_id == nil then
      return
    end
    if window.focused_block_id == ctx.block_id then
      return
    end
    local _, move_err = rex.session.move_block{
      block_id = ctx.block_id,
      anchor_block_id = window.focused_block_id,
    }
    if move_err ~= nil then
      error(move_err, 0)
    end
  end,
}

rex.action{
  name = "find_forward",
  title = "Search Forward in Copy Mode",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("pane.copy_mode.search", { direction = "forward" })
  end,
}

rex.action{
  name = "find_backward",
  title = "Search Backward in Copy Mode",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("pane.copy_mode.search", { direction = "backward" })
  end,
}

rex.action{
  name = "select_command",
  title = "Select Previous/Next Command",
  args = { direction = "string" },
  run = function(ctx, args)
    select_prompt(ctx, "command", args.direction)
  end,
}

rex.action{
  name = "select_output",
  title = "Select Output of Previous/Next Command",
  args = { direction = "string" },
  run = function(ctx, args)
    select_prompt(ctx, "output", args.direction)
  end,
}

rex.action{
  name = "grep_files",
  title = "Grep Files",
  run = function(ctx)
    popup(ctx, "tmux-grep | xargs -r tmux-vim")
  end,
}

rex.action{
  name = "pick_command",
  title = "Run Command in New Tab",
  run = function(ctx)
    popup(ctx, [[tmux-commands | xargs -r rex window new -c "$PWD" --]])
  end,
}

rex.action{
  name = "pick_command_right",
  title = "Run Command in Right Split",
  run = function(ctx)
    popup(ctx, [[tmux-commands | xargs -r rex split -b "$REX_TARGET_BLOCK" --split=right -c "$PWD" --]])
  end,
}

rex.action{
  name = "project_menu",
  title = "Project Menu",
  run = function(ctx)
    popup(ctx, "tmux-run menu")
  end,
}

rex.action{
  name = "project_commands",
  title = "Project Commands",
  run = function(ctx)
    popup(ctx, "tmux-run commands")
  end,
}

rex.action{
  name = "apps_menu",
  title = "Apps Menu",
  run = function(ctx)
    popup(ctx, "tmux-apps menu")
  end,
}

rex.action{
  name = "vim_save",
  title = "Vim: Save File",
  run = function(ctx)
    write_to_pane(ctx, "\027:w\n")
  end,
}

rex.action{
  name = "vim_save_all",
  title = "Vim: Save All Files",
  run = function(ctx)
    write_to_pane(ctx, "\027:wa\n")
  end,
}
