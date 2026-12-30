-- Rex configuration.
-- Behaves like alacritty/alacritty.toml (the reference for key bindings), which
-- sends the multiplexer prefix; Rex acts on Cmd combos directly, so every
-- binding below maps straight to an action.
-- Rex terms: tmux session = session, window/tab = tab, pane = pane.
-- Keys are written unshifted (Cmd+Shift+1, not Cmd+!).
-- See docs/terminal_cheatsheet.md for the full list.

local terminal = "com.superlogical.terminal"
local agent_list_script = (os.getenv("HOME") or "") .. "/.dotfiles/rex/agent-list.lua"

local function find_rex_cli()
  local home = os.getenv("HOME") or ""
  local candidates = {
    home .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex",
    "/opt/homebrew/bin/rex",
    "/usr/local/bin/rex",
    home .. "/.local/bin/rex",
  }
  for _, path in ipairs(candidates) do
    local file = io.open(path, "rb")
    if file ~= nil then
      file:close()
      return path
    end
  end
  return "rex"
end

local rex_cli = find_rex_cli()
local agent_cache
local agent_cache_time = 0
local agent_cache_ttl = 15
local client_cache = {}
local client_cache_ttl = 60

local function rex_cli_command(server_label, command)
  local argv = { rex_cli }
  if server_label ~= nil then
    argv[#argv + 1] = "-S"
    argv[#argv + 1] = server_label
  end
  for _, value in ipairs(command) do
    argv[#argv + 1] = value
  end
  return argv
end

local function rex_json_command(server_label, command)
  local result, exec_err = rex.exec(rex_cli_command(server_label, command))
  if exec_err ~= nil then
    return nil, exec_err
  end
  if not result.ok then
    return nil, result.stderr
  end
  return rex.json.decode(result.stdout), nil
end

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
rex.unbind("cmd+shift+[")
rex.unbind("cmd+shift+]")
rex.bind("cmd+q", "client.window.close")
for i = 1, 9 do
  rex.bind("cmd+shift+" .. i, "goto_agent", { index = i })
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
end

-- clipboard
rex.bind("cmd+c", "pane.copy")
rex.bind("cmd+v", "pane.paste")
rex.bind("cmd+alt+t", "translate")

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
rex.bind("cmd+.", "pane.view_activity")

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
-- It takes the focus unless opts.focus is false.
local function popup(ctx, command, opts)
  local options = {
    command = { "env", "REX_TARGET_BLOCK=" .. (ctx.block_id or ""), "bash", "-lc", command },
    shell = "none",
  }
  if ctx.block_id then
    options.cwd = pane_directory(ctx.block_id)
  end
  local _, err = rex.session.new_layer{
    bounds = { 0.1, 0.1, 0.8, 0.8 },
    focus = opts == nil or opts.focus ~= false,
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

-- tmux-sessions all: pick or create a session across servers, then show it in a new window.
rex.action{
  name = "all_sessions",
  title = "All Sessions in New Window",
  run = function(ctx)
    popup(ctx, "tmux-sessions --new-window all")
  end,
}

local function scan_agent_blocks(server_label, agents)
  local host_agents, err = rex_json_command(server_label, {
    "do", agent_list_script,
    "server=" .. (server_label or ""),
    "--json",
  })
  if err ~= nil then
    return err
  end
  for _, agent in ipairs(host_agents or {}) do
    agents[#agents + 1] = agent
  end
  return nil
end

local function select_agent_server(ctx, target)
  local client_label
  if ctx.client_id ~= nil then
    local cached_label = client_cache["label:" .. ctx.client_id]
    if cached_label ~= nil and os.time() - cached_label.at < client_cache_ttl then
      client_label = cached_label.value
    else
      local source_client, source_err = rex_json_command(ctx.server, {
        "client", "inspect", ctx.client_id, "--json",
      })
      if source_err == nil
        and source_client ~= nil
        and source_client.client ~= nil
        and source_client.client.info ~= nil
        and source_client.client.info.kind == "app" then
        client_label = source_client.client.info.label
        client_cache["label:" .. ctx.client_id] = {
          at = os.time(),
          value = client_label,
        }
      end
    end
  end

  local cache_key = "target:" .. (target.server or "") .. ":" .. (client_label or "")
  local cached_client = client_cache[cache_key]
  local client_id
  if cached_client ~= nil and os.time() - cached_client.at < client_cache_ttl then
    client_id = cached_client.value
  end
  if client_id == nil then
    local clients, clients_err = rex_json_command(target.server, { "client", "ls", "--json" })
    if clients_err ~= nil then
      error(clients_err, 0)
    end
    local fallback_client_id
    for _, client in ipairs(clients.clients or {}) do
      if client.info ~= nil and client.info.kind == "app" then
        fallback_client_id = fallback_client_id or client.client_id
        if client_label ~= nil and client.info.label == client_label then
          client_id = client.client_id
          break
        end
      end
    end
    client_id = client_id or fallback_client_id
    if client_id ~= nil then
      client_cache[cache_key] = { at = os.time(), value = client_id }
    end
  end
  if client_id == nil then
    error("No Rex app is connected to " .. (target.server or "the local host"), 0)
  end

  local command = { rex_cli }
  if target.server ~= nil then
    command[#command + 1] = "-S"
    command[#command + 1] = target.server
  end
  for _, value in ipairs({
    "-C", client_id, "do", "session.select",
    "session_id=" .. target.session_id,
    "window_id=" .. target.window_id,
  }) do
    command[#command + 1] = value
  end
  local selected, exec_err = rex.exec(command)
  if exec_err ~= nil then
    error(exec_err, 0)
  end
  if not selected.ok then
    error(selected.stderr, 0)
  end
end

-- Jump to the numbered agent in the same session/window/layout and host order
-- Rex uses when presenting host activity.
rex.action{
  name = "goto_agent",
  title = "Go to Agent by Number",
  args = { index = "integer" },
  run = function(ctx, args)
    local agents
    local scan_errors = {}
    if agent_cache ~= nil and os.time() - agent_cache_time < agent_cache_ttl then
      agents = agent_cache
    else
      agents = {}
      local current_err = scan_agent_blocks(nil, agents)
      if current_err ~= nil then
        scan_errors[#scan_errors + 1] = current_err
      end
      local server_labels = {}
      local seen_servers = {}
      if ctx.server ~= nil then
        seen_servers[ctx.server] = true
        server_labels[#server_labels + 1] = ctx.server
      end
      for _, label in ipairs(rex.servers()) do
        if not seen_servers[label] then
          seen_servers[label] = true
          server_labels[#server_labels + 1] = label
        end
      end
      local checked_hosts, hosts_err = rex_json_command(nil, { "hosts", "list", "--json" })
      if hosts_err ~= nil then
        scan_errors[#scan_errors + 1] = "hosts: " .. hosts_err
      else
        for _, host in ipairs(checked_hosts.hosts or {}) do
          local label = host.host.label
          if not seen_servers[label] then
            seen_servers[label] = true
            server_labels[#server_labels + 1] = label
          end
        end
      end
      for _, label in ipairs(server_labels) do
        local server_err = scan_agent_blocks(label, agents)
        if server_err ~= nil then
          scan_errors[#scan_errors + 1] = label .. ": " .. server_err
        end
      end
      if #scan_errors == 0 then
        agent_cache = agents
        agent_cache_time = os.time()
      end
    end

    local target = agents[args.index]
    if target == nil then
      if #scan_errors > 0 then
        error(table.concat(scan_errors, "; "), 0)
      end
      return nil
    end

    local focus_handle, focus_start_err = rex.exec.start(rex_cli_command(target.server, {
      "focus", "-s", target.session_id,
      "-w", target.window_id, target.block_id,
    }))
    if focus_start_err ~= nil then
      error(target.session_id .. ": " .. focus_start_err, 0)
    end
    select_agent_server(ctx, target)
    local focused, focus_err = focus_handle:wait()
    if focus_err ~= nil then
      error(target.session_id .. ": " .. focus_err, 0)
    end
    if not focused.ok then
      error(target.session_id .. ": " .. focused.stderr, 0)
    end
    return target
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

-- Rex has no call that returns the selection, so it goes through the clipboard.
-- The queued copy runs after this returns and acts on the focused pane, so the
-- popup must not take the focus: tmux-translate does once the copy is made.
-- With nothing selected, it translates what is already on the clipboard.
rex.action{
  name = "translate",
  title = "Translate and Speak Selection or Clipboard",
  run = function(ctx)
    if ctx.server ~= nil then
      error("translate works in sessions on this Mac only", 0)
    end
    local count, err = rex.exec({ "bash", "-lc", "tmux-translate --clipboard-count" })
    if err ~= nil then
      error(err, 0)
    end
    popup(ctx, "tmux-translate --clipboard " .. (tonumber(count.stdout) or 0), { focus = false })
    rex.client.queue("pane.copy")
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
