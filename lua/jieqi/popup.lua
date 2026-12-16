local M = {}
local palette, tasks = require("jieqi.palette"), require("jieqi.tasks")
local ns = vim.api.nvim_create_namespace("jieqi-popup")
local seen, win
local function close()
  if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  win = nil
end
function M.reset() close(); seen = nil end

local function build_lines(c, summary)
  local out, hls = {}, {}
  local function push(text, hl)
    out[#out + 1] = text
    if hl then hls[#out] = hl end
  end
  if c.festival then
    local fest = palette.themes[c.festival]
    push("今日节日 · " .. fest[1])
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

function M.show(c, manual)
  tasks.define_highlights()
  local lines, hls = build_lines(c, tasks.summary())
  if #lines == 0 and manual then lines = { "今天没有节日、纪念日或未完成事项" } end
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
  local height = math.min(#lines, vim.o.lines - 5)
  local avoid_top = vim.fn.screenrow() <= height + 3 and vim.fn.screencol() > vim.o.columns - width - 5
  local position = {
    relative = "editor", width = width, height = height, anchor = avoid_top and "SE" or "NE",
    row = avoid_top and vim.o.lines - 3 or 1, col = vim.o.columns - 2,
    style = "minimal", border = "rounded", focusable = false, zindex = 30,
  }
  local ok, id = pcall(vim.api.nvim_open_win, buf, false, position)
  if not ok then pcall(vim.api.nvim_buf_delete, buf, { force = true }); return false end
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

return M
