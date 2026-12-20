local M = {}
local palette, tasks = require("jieqi.palette"), require("jieqi.tasks")
local ns = vim.api.nvim_create_namespace("jieqi-popup")
local sticky_ns = vim.api.nvim_create_namespace("jieqi-sticky")
local seen, win
local arrival = require("jieqi.arrival")
local flights = {}

local function landing(height, width, reserve)
  local row = math.max(0, vim.o.lines - vim.o.cmdheight - 4 - height - (reserve or 0))
  local left = vim.fn.screenrow() >= row and vim.fn.screencol() > vim.o.columns - width - 5
  return row, left and width + 4 or vim.o.columns - 2
end

-- Track a single flight per window. Updating a countdown never starts a new flight.
local function open_reminder(buf, cfg, focused, urgent)
  local target = cfg.row
  local motion = vim.g.jieqi_welcome_motion
  local animate = not focused and motion ~= false and motion ~= 0 and vim.env.NVIM_JIEQI_MOTION ~= "0"
  if animate then cfg.row = 0 end
  local ok, id = pcall(vim.api.nvim_open_win, buf, focused, cfg)
  if not ok then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    return nil
  end
  vim.api.nvim_set_hl(0, "JieqiNotice", {fg="#EAF4FF", bg="#1D3045", default=true})
  vim.api.nvim_set_hl(0, "JieqiNoticeEdge", {fg="#71D8FF", bg="#1D3045", bold=true, default=true})
  vim.api.nvim_set_hl(0, "JieqiUrgentEdge", {fg="#FFBB66", bg="#1D3045", bold=true, default=true})
  local edge = urgent and "JieqiUrgentEdge" or "JieqiNoticeEdge"
  vim.wo[id].winhighlight = "Normal:JieqiNotice,NormalFloat:JieqiNotice,FloatBorder:" .. edge .. ",FloatTitle:" .. edge
  vim.wo[id].winblend = 0
  if animate and target > 0 then
    local flight = {start=vim.uv.hrtime(), target=target, row=0}
    flights[id] = flight
    local function tick()
      if flights[id] ~= flight then return end
      if not vim.api.nvim_win_is_valid(id) then flights[id]=nil; return end
      local elapsed = (vim.uv.hrtime()-flight.start)/1e9
      local next_row = math.floor(flight.target * arrival.progress(elapsed,.42) + .5)
      if next_row ~= flight.row then
        flight.row = next_row
        local moved = pcall(vim.api.nvim_win_set_config, id, {
          relative="editor", anchor="NE", row=next_row, col=cfg.col,
        })
        if not moved then flights[id]=nil; return end
      end
      if elapsed < .42 then vim.defer_fn(tick, 24) else flights[id]=nil end
    end
    vim.defer_fn(tick, 24)
  end
  return id
end

local sticky = {
  win = nil,
  buf = nil,
  rows = {},
  numbered = {},
  prev_win = nil,
  is_sticky = false,
  dismissed_sig = nil,
}

local function close()
  if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  win = nil
end

local function close_sticky()
  if sticky.win and vim.api.nvim_win_is_valid(sticky.win) then
    pcall(vim.api.nvim_win_close, sticky.win, true)
  end
  sticky.win = nil
  sticky.buf = nil
  sticky.rows = {}
  sticky.numbered = {}
  sticky.is_sticky = false
end

function M.reset()
  close()
  close_sticky()
  seen = nil
  sticky.dismissed_sig = nil
  sticky.prev_win = nil
end

local function truncate(text, width)
  if vim.fn.strdisplaywidth(text) <= width then return text end
  local head = ""
  for i = 0, vim.fn.strchars(text) - 1 do
    local char = vim.fn.strcharpart(text, i, 1)
    if vim.fn.strdisplaywidth(head .. char) > width - 1 then break end
    head = head .. char
  end
  return head .. "…"
end

local function build_lines(c, summary, manual)
  local out, hls = {}, {}
  local function push(text, hl)
    out[#out + 1] = text
    if hl then hls[#out] = hl end
  end
  local calendar = require("jieqi.calendar")
  if manual then push(calendar.date_label(c.date)) end
  local countdown = calendar.countdown(c.date, not manual and 3)
  if countdown then
    local theme = c.festival and palette.themes[c.festival]
    push(countdown .. (theme and (" · " .. theme[1]) or ""))
  end
  for i = 1, math.min(2, #c.events) do push("纪念日 · " .. c.events[i].name) end
  if #c.events > 2 then push(("另有 %d 项纪念日"):format(#c.events - 2)) end
  if summary then
    if #summary.pinned > 0 then
      push(("重要事项 · %d 项"):format(#summary.pinned))
    end
    if summary.count > 0 then
      push(("任务 / 待办 · %d 项未完成"):format(summary.count))
      if c.config.show_important_titles and summary.items and #summary.items > 0 then
        local limit = math.min(5, #summary.items)
        for i = 1, limit do
          local item = summary.items[i]
          local prefix = item.important and "  ★ " or "  · "
          local suffix = item.timer and (" [" .. item.timer.label .. "]") or ""
          push(prefix .. item.text .. suffix, item.timer and item.timer.hl or nil)
        end
        if #summary.items > limit then
          push(("  ……另有 %d 项"):format(#summary.items - limit))
        end
      end
    end
  end
  return out, hls
end

function M.lines(c, summary)
  local out = build_lines(c, summary)
  return out
end

function M.show(c, manual)
  tasks.define_highlights()
  local summary = tasks.summary()
  local lines, hls = build_lines(c, summary, manual)
  if manual and #lines == 1 then lines[2] = "今天没有节日、纪念日或未完成事项" end
  if #lines == 0 or vim.o.columns < 28 or vim.o.lines < 14 then return false end
  local width = math.min(50, vim.o.columns - 6)
  for i, text in ipairs(lines) do lines[i] = " " .. truncate(text, width - 2) end
  close()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  for row, hl in pairs(hls) do
    vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { line_hl_group = hl })
  end
  -- The daily reminder can open just before the urgent window on the same tick.
  local urgent_count = #tasks.urgent_items(summary, 20 * 60)
  local reserve = sticky.win and vim.api.nvim_win_is_valid(sticky.win)
    and vim.api.nvim_win_get_height(sticky.win) + 3
    or (urgent_count > 0 and math.min(urgent_count, 6) + 3 or 0)
  local height = math.max(1, math.min(#lines, vim.o.lines - vim.o.cmdheight - 4 - reserve))
  local row, col = landing(height, width, reserve)
  if reserve > 0 and vim.o.columns >= width + 64 then col = width + 4 end
  local id = open_reminder(buf, {
    relative = "editor", width = width, height = height, anchor = "NE",
    row = row, col = col, title = " 节序 · 今日提醒 ", title_pos = "center",
    style = "minimal", border = "rounded", focusable = false, zindex = 36,
  }, false, false)
  if not id then return false end
  win = id
  vim.defer_fn(function() if win == id then close() end end, c.config.reminder_ms)
  return true
end

function M.maybe(c)
  if seen == c.date or #vim.api.nvim_list_uis() == 0 or vim.api.nvim_get_mode().mode ~= "n"
    or vim.bo.filetype == "jieqi" or vim.bo.buftype ~= "" then return false end
  if M.show(c) then seen = c.date; return true end
  return false
end

local function refresh_other_views()
  if package.loaded["jieqi.list"] then require("jieqi.list").redraw() end
  if package.loaded["jieqi.welcome"] then
    local ok_w, welcome = pcall(require, "jieqi.welcome")
    if ok_w and welcome.refresh_dashboard then welcome.refresh_dashboard() end
  end
end

local function urgent_signature(items)
  local keys = {}
  for _, it in ipairs(items) do
    keys[#keys + 1] = tostring(it.due_at or 0) .. ":" .. tostring(it.text or "")
  end
  table.sort(keys)
  return table.concat(keys, "|")
end

local function restore_prev_win()
  if sticky.prev_win and vim.api.nvim_win_is_valid(sticky.prev_win)
    and sticky.prev_win ~= sticky.win then
    pcall(vim.api.nvim_set_current_win, sticky.prev_win)
  end
end

local render_sticky

local function toggle_entry(entry)
  if not entry then return end
  local ok, err = tasks.toggle(entry.index, entry.raw)
  if not ok then
    vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" })
    return
  end
  vim.notify("已完成：" .. entry.text, vim.log.levels.INFO, { title = "节序" })
  refresh_other_views()
  local summary = tasks.summary()
  local urgent = tasks.urgent_items(summary, 20 * 60)
  local focused = sticky.win and vim.api.nvim_get_current_win() == sticky.win
  if sticky.is_sticky and #urgent == 0 then
    restore_prev_win()
    close_sticky()
    return
  end
  if not summary or summary.count == 0 then
    restore_prev_win()
    close_sticky()
    return
  end
  render_sticky(summary, focused)
end

local function bind_sticky_keys(buf)
  local function map(lhs, desc, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, silent = true, nowait = true, desc = "节序：" .. desc })
  end

  local function current_entry()
    local line_no = vim.api.nvim_win_get_cursor(0)[1]
    return sticky.rows[line_no]
  end

  local function leave_or_close()
    local was_sticky = sticky.is_sticky
    restore_prev_win()
    if was_sticky then
      local summary = tasks.summary()
      if summary and #tasks.urgent_items(summary, 20 * 60) > 0 then
        render_sticky(summary, false)
        return
      end
    end
    close_sticky()
  end

  map("q", "返回编辑窗口", leave_or_close)
  map("<Esc>", "返回编辑窗口", leave_or_close)
  map("H", "临时隐藏常驻浮窗", function()
    local summary = tasks.summary()
    local urgent = tasks.urgent_items(summary, 20 * 60)
    sticky.dismissed_sig = urgent_signature(urgent)
    restore_prev_win()
    close_sticky()
    vim.notify("已暂时隐藏临近待办浮窗（:JieqiFocus 可随时重新打开）", vim.log.levels.INFO, { title = "节序" })
  end)

  for _, key in ipairs({ "<CR>", "<Space>", "x" }) do
    map(key, "勾选完成当前任务", function() toggle_entry(current_entry()) end)
  end
  for n = 1, 5 do
    map(tostring(n), "快速勾选第 " .. n .. " 项", function() toggle_entry(sticky.numbered[n]) end)
  end

  map("!", "切换重要标记", function()
    local entry = current_entry()
    if not entry then return end
    local ok, err = tasks.pin(entry.index, entry.raw)
    if not ok then vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" }); return end
    refresh_other_views()
    render_sticky(tasks.summary(), true)
  end)

  map("T", "修改计时", function()
    local entry = current_entry()
    if not entry then return end
    require("jieqi.prompt").pick_timer({
      title = "节序 · 修改计时",
      subject = entry.text,
      allow_clear = true,
    }, function(due_at)
      local ok, err = tasks.set_due(entry.index, entry.raw, due_at)
      if not ok then vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" }); return end
      refresh_other_views()
      local summary = tasks.summary()
      if sticky.is_sticky and #tasks.urgent_items(summary, 20 * 60) == 0 then
        restore_prev_win()
        close_sticky()
      elseif sticky.win and vim.api.nvim_win_is_valid(sticky.win) then
        render_sticky(summary, vim.api.nvim_get_current_win() == sticky.win)
      end
    end)
  end)

  map("l", "打开完整清单", function()
    restore_prev_win()
    if not sticky.is_sticky then close_sticky() end
    require("jieqi.list").open("list")
  end)
end

render_sticky = function(summary, focused)
  tasks.define_highlights()
  local urgent = tasks.urgent_items(summary, 20 * 60)
  local source = (sticky.is_sticky and #urgent > 0) and urgent or (summary and summary.items or {})
  if #source == 0 then
    close_sticky()
    return false
  end
  if vim.o.columns < 34 or vim.o.lines < 12 then return false end

  local width = math.min(54, vim.o.columns - 6)
  local lines, hls, rows, numbered = {}, {}, {}, {}
  local limit = math.min(5, #source)
  for i = 1, limit do
    local entry = source[i]
    local star = entry.important and "★" or " "
    local tag = entry.timer and (" [" .. entry.timer.label .. "]") or ""
    local raw_line = (" %d.[ ] %s%s%s"):format(i, star == "★" and "★ " or "", entry.text, tag)
    lines[#lines + 1] = truncate(raw_line, width - 1)
    rows[#lines] = entry
    numbered[i] = entry
    if entry.timer and entry.timer.hl then
      hls[#lines] = entry.timer.hl
    end
  end
  if #source > limit then
    lines[#lines + 1] = (" ……另有 %d 项（按 l 打开完整清单）"):format(#source - limit)
    hls[#lines] = "Comment"
  end

  sticky.rows = rows
  sticky.numbered = numbered

  local height = math.min(#lines, vim.o.lines - 6)
  local title = focused and " 节序 · 勾选完成 " or " 节序 · 临近待办 "
  local footer = focused and " Enter/1-5 完成 · T 计时 · q 返回 · H 隐藏 " or " <leader>Jf 聚焦勾选 "

  local row, col = landing(height, width)
  if sticky.win and vim.api.nvim_win_is_valid(sticky.win) then
    local flight = flights[sticky.win]
    local previous = vim.api.nvim_win_get_config(sticky.win)
    if sticky.columns == vim.o.columns then col = previous.col end
    if flight and not focused and sticky.columns == vim.o.columns then
      flight.target, row = row, flight.row
    else
      flights[sticky.win] = nil
    end
  end
  sticky.columns = vim.o.columns
  local win_cfg = {
    relative = "editor",
    width = width,
    height = height,
    anchor = "NE",
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = "center",
    footer = footer,
    footer_pos = "center",
    focusable = true,
    zindex = 35,
  }

  if sticky.win and vim.api.nvim_win_is_valid(sticky.win) and sticky.buf and vim.api.nvim_buf_is_valid(sticky.buf) then
    local cur_row = focused and vim.api.nvim_win_get_cursor(sticky.win)[1] or 1
    vim.bo[sticky.buf].modifiable = true
    vim.api.nvim_buf_set_lines(sticky.buf, 0, -1, false, lines)
    vim.bo[sticky.buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(sticky.buf, sticky_ns, 0, -1)
    for row, hl in pairs(hls) do
      vim.api.nvim_buf_set_extmark(sticky.buf, sticky_ns, row - 1, 0, { line_hl_group = hl })
    end
    pcall(vim.api.nvim_win_set_config, sticky.win, win_cfg)
    if focused then
      local clamped = math.max(1, math.min(cur_row, limit))
      pcall(vim.api.nvim_win_set_cursor, sticky.win, { clamped, 0 })
    end
    return true
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  for row, hl in pairs(hls) do
    vim.api.nvim_buf_set_extmark(buf, sticky_ns, row - 1, 0, { line_hl_group = hl })
  end
  bind_sticky_keys(buf)

  local id = open_reminder(buf, win_cfg, focused == true, true)
  if not id then return false end
  sticky.win = id
  sticky.buf = buf
  vim.wo[id].cursorline = true
  vim.wo[id].wrap = false
  return true
end

--- 同步 <= 20 分钟常驻提醒浮窗（不抢焦点）
function M.sync_sticky(c, opts)
  opts = opts or {}
  if not opts.force_ui and #vim.api.nvim_list_uis() == 0 then return false end
  if vim.bo.filetype == "jieqi" then
    if sticky.is_sticky and not (sticky.win and vim.api.nvim_get_current_win() == sticky.win) then
      close_sticky()
    end
    return false
  end

  local summary = tasks.summary(nil, opts.now)
  local urgent = tasks.urgent_items(summary, 20 * 60)
  if #urgent == 0 then
    sticky.dismissed_sig = nil
    if sticky.is_sticky and not (sticky.win and vim.api.nvim_get_current_win() == sticky.win) then
      close_sticky()
    end
    return false
  end

  local sig = urgent_signature(urgent)
  if sticky.dismissed_sig == sig then
    return false
  end
  sticky.dismissed_sig = nil
  sticky.is_sticky = true
  local focused = sticky.win and vim.api.nvim_win_is_valid(sticky.win) and vim.api.nvim_get_current_win() == sticky.win
  return render_sticky(summary, focused)
end

--- 主动聚焦/打开任务浮窗以进行勾选完成
function M.focus(c)
  local summary = tasks.summary()
  if not summary or summary.count == 0 then
    vim.notify("当前没有未完成的任务或待办", vim.log.levels.INFO, { title = "节序" })
    return false
  end
  local cur_win = vim.api.nvim_get_current_win()
  if cur_win ~= sticky.win then
    sticky.prev_win = cur_win
  end
  sticky.dismissed_sig = nil
  sticky.is_sticky = #tasks.urgent_items(summary, 20 * 60) > 0
  if not render_sticky(summary, true) then return false end
  if sticky.win and vim.api.nvim_win_is_valid(sticky.win) then
    vim.api.nvim_set_current_win(sticky.win)
    pcall(vim.api.nvim_win_set_cursor, sticky.win, { 1, 0 })
  end
  return true
end

function M.sticky_win()
  return sticky.win and vim.api.nvim_win_is_valid(sticky.win) and sticky.win or nil
end

return M
