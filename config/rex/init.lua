-- Herdr と同じ ctrl+space prefix シーケンス。

local PREFIX = "ctrl+space"

local function seq(key)
  return PREFIX .. ">" .. key
end

-- Focused pane の cwd。無いと floating がホーム等で起動する。
local function focused_cwd()
  local blk = rex.block()
  if not blk then
    return nil
  end
  local proc = blk:process({})
  if proc then
    if proc.foreground and proc.foreground.cwd then
      return proc.foreground.cwd
    end
    for _, p in ipairs(proc.ancestors or {}) do
      if p.cwd then
        return p.cwd
      end
    end
  end
  local reported = blk:pwd({})
  if reported and reported.pwd then
    local pwd = reported.pwd
    if pwd:sub(1, 7) == "file://" then
      return pwd:match("^file://[^/]*(/.*)$")
    end
    return pwd
  end
end

local function bind_popup(key, name, title, command)
  rex.action({
    name = name,
    title = title,
    category = "Popup",
    run = function()
      local options = {
        command = command,
        shell = "none",
      }
      local cwd = focused_cwd()
      if cwd then
        options.cwd = cwd
      end
      local _, err = rex.session.new_layer({
        bounds = { x = 0.1, y = 0.1, w = 0.8, h = 0.8 },
        focus = true,
        layout = {
          block = {
            flavor = "com.superlogical.terminal.shell",
            label = title,
            options = options,
          },
        },
      })
      if err then
        return nil, err
      end
    end,
  })
  rex.bind(seq(key), name)
end

-- session.list の並びは Herdr workspace 番号に相当する。
rex.action({
  name = "goto_session",
  title = "Go to Session by Index",
  category = "Session",
  args = { index = "integer" },
  run = function(_, args)
    local res, err = rex.call("session.list", {})
    if not res then
      return nil, err
    end
    local sessions = res.sessions or {}
    local target = sessions[args.index]
    if not target then
      return nil, "no session at index " .. tostring(args.index)
    end
    rex.client.queue("session.select", { session_id = target.session_id })
  end,
})

-- シーケンス開始キーを端末へ通すには二重押しが要る。
rex.bind(seq(PREFIX), "pane.send_key", { key = PREFIX })

rex.bind(seq("h"), "pane.focus.left")
rex.bind(seq("j"), "pane.focus.down")
rex.bind(seq("k"), "pane.focus.up")
rex.bind(seq("l"), "pane.focus.right")
rex.bind(seq("p"), "pane.focus_previous")
rex.bind(seq("-"), "pane.split.down")
rex.bind(seq("[Backslash]"), "pane.split.right")
rex.bind(seq("x"), "pane.close")
rex.bind(seq("f"), "pane.zoom")

rex.mode("resize", { exclusive = true })
rex.bind(seq("shift+="), "client.mode.enter", { name = "resize" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")

rex.bind(seq("t"), "client.tab.new")
rex.bind(seq("shift+w"), "client.tab.close")
rex.bind(seq("tab"), "client.tab.next")
rex.bind(seq("shift+tab"), "client.tab.previous")
for i = 1, 9 do
  rex.bind(seq(tostring(i)), "client.tab.goto", { index = i })
end

rex.bind(seq("space"), "session.switch")
rex.bind(seq("shift+,"), "session.rename")
rex.bind(seq("shift+j"), "session.next")
rex.bind(seq("shift+k"), "session.previous")
for i = 1, 9 do
  rex.bind(seq("shift+" .. tostring(i)), "goto_session", { index = i })
end

rex.bind(seq("r"), "pane.copy_mode.enter")
rex.bind(seq("shift+r"), "client.config.reload")

-- Herdr は mise x 経由だったが、Rex の terminal PATH では mise が壊れた shim に解決される。
bind_popup("g", "popup_lazygit", "lazygit", { "lazygit" })
bind_popup("e", "popup_nvim", "nvim", { "nvim" })
bind_popup("o", "popup_fish", "fish", { "fish" })
