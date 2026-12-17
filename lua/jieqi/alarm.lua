local M = {}
local state = require("jieqi.state")

M.modes = { "system", "chime", "bell", "off" }
local LABELS = {
  system = "系统提示音",
  chime = "双音叮咚",
  bell = "终端响铃",
  off = "静音",
}

M.intervals = { "5m", "10m", "stage", "due" }
local INTERVAL_LABELS = {
  ["5m"] = "每 5 分钟",
  ["10m"] = "每 10 分钟",
  stage = "仅节点(20/10/5/0m)",
  due = "仅到期",
}
local INTERVAL_SECONDS = {
  ["5m"] = 5 * 60,
  ["10m"] = 10 * 60,
}

-- 内存态记录周期提醒，避免每次 15s 轮询都写盘
local tracker = {
  last_ping = {},
  last_stage = {},
}

function M.reset_tracker()
  tracker.last_ping = {}
  tracker.last_stage = {}
end

local function read_cfg()
  local saved = state.read("alarm")
  if type(saved) ~= "table" then return { mode = "system", interval = "5m" } end
  local mode = LABELS[saved.mode] and saved.mode or "system"
  local interval = INTERVAL_LABELS[saved.interval] and saved.interval or "5m"
  return { mode = mode, interval = interval }
end

function M.mode()
  return read_cfg().mode
end

function M.label(mode)
  return LABELS[mode or M.mode()] or LABELS.system
end

function M.set_mode(mode)
  if not LABELS[mode] then return nil, "未知铃声模式" end
  local saved = read_cfg()
  saved.mode = mode
  return state.write("alarm", saved)
end

function M.cycle()
  local cur = M.mode()
  local next_mode = M.modes[1]
  for i, m in ipairs(M.modes) do
    if m == cur then
      next_mode = M.modes[(i % #M.modes) + 1]
      break
    end
  end
  local ok, err = M.set_mode(next_mode)
  if not ok then return nil, err end
  return next_mode
end

function M.interval()
  return read_cfg().interval
end

function M.interval_label(interval)
  return INTERVAL_LABELS[interval or M.interval()] or INTERVAL_LABELS["5m"]
end

function M.set_interval(interval)
  if not INTERVAL_LABELS[interval] then return nil, "未知提醒节奏" end
  local saved = read_cfg()
  saved.interval = interval
  return state.write("alarm", saved)
end

function M.cycle_interval()
  local cur = M.interval()
  local next_iv = M.intervals[1]
  for i, iv in ipairs(M.intervals) do
    if iv == cur then
      next_iv = M.intervals[(i % #M.intervals) + 1]
      break
    end
  end
  local ok, err = M.set_interval(next_iv)
  if not ok then return nil, err end
  return next_iv
end

local function is_windows()
  return vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1
end

local function ps_escape(str)
  return tostring(str or ""):gsub("'", "''"):gsub("[\r\n]+", " ")
end

function M.play(mode)
  mode = mode or M.mode()
  if mode == "off" or #vim.api.nvim_list_uis() == 0 then return end
  if mode == "bell" then
    pcall(vim.api.nvim_out_write, "\a")
    return
  end
  if is_windows() then
    local script = mode == "chime"
      and "[console]::Beep(880,140); Start-Sleep -Milliseconds 60; [console]::Beep(1175,200)"
      or "[System.Media.SystemSounds]::Exclamation.Play(); Start-Sleep -Milliseconds 300"
    pcall(vim.system, { "powershell", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", script }, { timeout = 3000 })
  elseif vim.fn.has("mac") == 1 then
    local sound = mode == "chime" and "/System/Library/Sounds/Glass.aiff" or "/System/Library/Sounds/Ping.aiff"
    if vim.fn.executable("afplay") == 1 then
      pcall(vim.system, { "afplay", sound }, { timeout = 3000 })
    else
      pcall(vim.api.nvim_out_write, "\a")
    end
  else
    pcall(vim.api.nvim_out_write, "\a")
  end
end

local function host_desktop_notify(title, body)
  if #vim.api.nvim_list_uis() == 0 then return end
  if is_windows() then
    local ps = table.concat({
      "Add-Type -AssemblyName System.Windows.Forms;",
      "Add-Type -AssemblyName System.Drawing;",
      "$n = New-Object System.Windows.Forms.NotifyIcon;",
      "$n.Icon = [System.Drawing.SystemIcons]::Information;",
      "$n.Visible = $true;",
      ("$n.ShowBalloonTip(6000, '%s', '%s', [System.Windows.Forms.ToolTipIcon]::Warning);"):format(ps_escape(title), ps_escape(body)),
      "Start-Sleep -Milliseconds 6500; $n.Dispose()",
    }, " ")
    pcall(vim.system, { "powershell", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", ps }, { timeout = 8000 })
  elseif vim.fn.has("mac") == 1 and vim.fn.executable("osascript") == 1 then
    local script = ('display notification "%s" with title "%s"'):format(body:gsub('"', '\\"'), title:gsub('"', '\\"'))
    pcall(vim.system, { "osascript", "-e", script }, { timeout = 3000 })
  elseif vim.fn.executable("notify-send") == 1 then
    pcall(vim.system, { "notify-send", "-u", "normal", title, body }, { timeout = 3000 })
  end
end

local function stage_of(rem)
  if rem <= 0 then return 0 end
  if rem <= 5 * 60 then return 5 end
  if rem <= 10 * 60 then return 10 end
  if rem <= 20 * 60 then return 20 end
  return 99
end

local function item_key(item)
  return tostring(item.due_at or 0) .. ":" .. tostring(item.text or "")
end

--- 计算本次轮询需要周期/节点提醒的带计时未完成任务（不重复触发刚到期已播报的任务）
function M.collect_reminders(summary, now, skip_keys)
  now = now or os.time()
  skip_keys = skip_keys or {}
  local iv = M.interval()
  if iv == "due" or not summary or not summary.items then return {} end

  local period = INTERVAL_SECONDS[iv]
  local active_keys = {}
  local to_remind = {}

  for _, item in ipairs(summary.items) do
    if item.due_at and item.timer then
      local key = item_key(item)
      active_keys[key] = true
      local st = stage_of(item.timer.remaining)
      local prev_st = tracker.last_stage[key]
      local prev_ping = tracker.last_ping[key]

      local stage_crossed = st < 99 and (prev_st == nil or st < prev_st)
      local period_due = period ~= nil and prev_ping ~= nil and (now - prev_ping) >= period

      if skip_keys[key] then
        tracker.last_stage[key] = st
        tracker.last_ping[key] = now
      elseif stage_crossed or period_due then
        tracker.last_stage[key] = st
        tracker.last_ping[key] = now
        to_remind[#to_remind + 1] = item
      else
        if prev_st == nil then tracker.last_stage[key] = st end
        if prev_ping == nil then tracker.last_ping[key] = now end
      end
    end
  end

  -- 清理已完成或已删除任务的内存记录
  for key in pairs(tracker.last_stage) do
    if not active_keys[key] then
      tracker.last_stage[key] = nil
      tracker.last_ping[key] = nil
    end
  end

  return to_remind
end

function M.notify_due(items)
  if not items or #items == 0 then return end
  local names = {}
  for i = 1, math.min(3, #items) do names[#names + 1] = items[i].text end
  local suffix = #items > 3 and (" 等 %d 项"):format(#items) or ""
  local msg = "任务已到期：" .. table.concat(names, "、") .. suffix
  vim.notify(msg, vim.log.levels.WARN, { title = "节序 · 到期提醒" })
  M.play()
  host_desktop_notify("节序 · 任务到期", table.concat(names, " / ") .. suffix)
end

function M.notify_reminders(items)
  if not items or #items == 0 then return end
  local parts = {}
  for i = 1, math.min(3, #items) do
    local it = items[i]
    local tag = it.timer and ("[" .. it.timer.label .. "]") or ""
    parts[#parts + 1] = it.text .. (tag ~= "" and (" " .. tag) or "")
  end
  local suffix = #items > 3 and (" 等 %d 项"):format(#items) or ""
  local msg = "倒计时提醒：" .. table.concat(parts, "、") .. suffix
  vim.notify(msg, vim.log.levels.WARN, { title = "节序 · 进度提醒" })
  M.play()
  host_desktop_notify("节序 · 任务提醒", table.concat(parts, " / ") .. suffix)
end

return M
