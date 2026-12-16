local M = {}
local state = require("jieqi.state")

M.modes = { "system", "chime", "bell", "off" }
local LABELS = {
  system = "系统提示音",
  chime = "双音叮咚",
  bell = "终端响铃",
  off = "静音",
}

local function read_cfg()
  local saved = state.read("alarm")
  if type(saved) ~= "table" then return { mode = "system" } end
  local mode = LABELS[saved.mode] and saved.mode or "system"
  return { mode = mode }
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

return M
