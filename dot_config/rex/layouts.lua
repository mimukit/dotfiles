-- Session layouts that replace the tmuxinator projects.

local session = require("session")

-- A shell that types a command at its first prompt, so zsh aliases work
-- and the shell stays open after the command, as in tmuxinator.
local function shell(label, input, cwd)
  return rex.layout.block{
    flavor = "com.superlogical.terminal.shell",
    label = label,
    options = {
      cwd = cwd,
      initial_input = input .. "\n",
    },
  }
end

-- upx: the old tmuxinator "upx" project (system_updates), three panes
-- stacked top to bottom. Ctrl+B Shift+U, the palette, or `rex do upx`.
rex.action{
  name = "upx",
  title = "System Updates",
  description = "Run brew, topgrade, and atuin sync in three stacked panes.",
  category = "Sessions",
  keywords = "upx update upgrade brew topgrade atuin tmuxinator",
  run = function(ctx, args)
    local home = os.getenv("HOME")
    session.open("system_updates", {
      window_label = "system_updates",
      layout = rex.layout.vertical(1 / 3,
        shell("brew_update", "brewupx", home),
        rex.layout.vertical(1 / 2,
          shell("topgrade", "topgrade", home),
          shell("misc", "atuin sync; exit", home))),
    })
  end,
}

rex.bind("ctrl+b>shift+u", "upx")

local devaloy_hosts = { "devaloy-nova", "devaloy-metal" }

-- Run fn, and record its error under name so the other hosts still run.
local function attempt(failures, name, fn)
  local ok, err = pcall(fn)
  if not ok then
    failures[#failures + 1] = name .. ": " .. tostring(err)
  end
end

local function raise(failures)
  if #failures > 0 then
    error(table.concat(failures, "\n"), 0)
  end
end

-- Open a session that runs input on each Devaloy host.
local function ensure_on_devaloy(label, input, failures)
  for _, host in ipairs(devaloy_hosts) do
    attempt(failures, host, function()
      session.ensure(label, {
        window_label = label,
        layout = shell(label, input),
      }, rex.server(host))
    end)
  end
end

rex.action{
  name = "devup",
  title = "Devaloy Updates",
  description = "Open an update session on each Devaloy host.",
  category = "Sessions",
  keywords = "devup devaloy update remote hosts",
  run = function()
    local failures = {}
    ensure_on_devaloy("devaloy_update", "devaloy update", failures)
    raise(failures)
  end,
}

rex.bind("ctrl+b>shift+d", "devup")

-- skillup: run the skmi alias on this Mac and on each Devaloy host.
-- Ctrl+B Shift+K, the palette, or `rex do skillup`.
rex.action{
  name = "skillup",
  title = "Skill Updates",
  description = "Update agent skills on this Mac and each Devaloy host.",
  category = "Sessions",
  keywords = "skillup skmi skills agent update remote hosts devaloy macbook",
  run = function()
    local failures = {}
    attempt(failures, "this Mac", function()
      session.open("skill_update", {
        window_label = "skill_update",
        layout = shell("skill_update", "skmi", os.getenv("HOME")),
      })
    end)
    ensure_on_devaloy("skill_update", "skmi", failures)
    raise(failures)
  end,
}

rex.bind("ctrl+b>shift+k", "skillup")
