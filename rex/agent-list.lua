local terminal = "com.superlogical.terminal"
local agents = {}

local sessions, sessions_err = rex.call("session.list")
if sessions_err ~= nil then
  error(sessions_err, 0)
end

for _, session in ipairs(sessions.sessions or {}) do
  local view, view_err = rex.call("session.attach", {
    session_id = session.session_id,
  })
  if view_err ~= nil then
    error(view_err, 0)
  end
  view = view.view
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.creator_name == terminal then
          local status, status_err = rex.block.call(terminal, "program_status", {
            session_id = session.session_id,
            block_id = block.block_id,
          })
          if status_err ~= nil then
            error(status_err, 0)
          end
          local record = (status.records or {})[1]
          if record ~= nil then
            agents[#agents + 1] = {
              server = rex.args.server ~= "" and rex.args.server or nil,
              session_id = session.session_id,
              window_id = window.window_id,
              block_id = block.block_id,
              state = record.state,
              updated_at = record.updated_at or "",
            }
          end
        end
      end
    end
  end
end

return agents
