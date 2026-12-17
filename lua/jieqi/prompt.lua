local M = {}
local tasks = require("jieqi.tasks")

local function close_win(win)
  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end
end

-- Only an explicit y confirms. Enter and closing the window are safe defaults.
function M.confirm(title, subject, on_yes)
  local parent = vim.api.nvim_get_current_win()
  local parent_buf = vim.api.nvim_get_current_buf()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local width = math.max(1, math.min(64, vim.o.columns - 6))
  local height = math.max(1, math.min(5, vim.o.lines - 4))
  local lines = { "", "  " .. subject, "", "  y 确认    n / Esc 取消", "" }
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", style = "minimal", border = "rounded", zindex = 150,
    title = " " .. title .. " ", title_pos = "center", width = width, height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2) - 1),
  })
  vim.wo[win].wrap = false
  vim.api.nvim_buf_add_highlight(buf, -1, "WarningMsg", 3, 0, -1)
  local function finish(yes)
    close_win(win)
    if vim.api.nvim_win_is_valid(parent) and vim.api.nvim_win_get_buf(parent) == parent_buf then
      vim.api.nvim_set_current_win(parent)
      if yes then on_yes() end
    end
  end
  local opts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set("n", "y", function() finish(true) end, opts)
  for _, k in ipairs({ "n", "q", "<Esc>", "<CR>" }) do
    vim.keymap.set("n", k, function() finish(false) end, opts)
  end
end

local function text_float(opts, on_submit)
  if #vim.api.nvim_list_uis() == 0 or vim.o.columns < 36 or vim.o.lines < 10 then
    vim.ui.input({ prompt = opts.fallback_prompt or "输入：", default = opts.default or "" }, function(val)
      if val ~= nil then on_submit(val) end
    end)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].swapfile = false
  if opts.default and opts.default ~= "" then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { opts.default })
  end

  local width = math.min(opts.width or 54, vim.o.columns - 6)
  local win_opts = {
    zindex = 150,
    relative = "editor",
    style = "minimal",
    border = "rounded",
    title = " " .. (opts.title or "节序") .. " ",
    title_pos = "center",
    width = width,
    height = 1,
    row = math.max(1, math.floor((vim.o.lines - 5) / 2)),
    col = math.max(1, math.floor((vim.o.columns - width) / 2)),
  }
  if opts.footer then
    win_opts.footer = " " .. opts.footer .. " "
    win_opts.footer_pos = "center"
  end

  local win = vim.api.nvim_open_win(buf, true, win_opts)
  vim.wo[win].wrap = false

  local done = false
  local function finish(submit)
    if done then return end
    done = true
    local text = ""
    if vim.api.nvim_buf_is_valid(buf) then
      text = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    end
    vim.cmd("stopinsert")
    close_win(win)
    if submit then on_submit(text) end
  end

  for _, mode in ipairs({ "i", "n" }) do
    vim.keymap.set(mode, "<CR>", function() finish(true) end, { buffer = buf, silent = true, nowait = true })
    vim.keymap.set(mode, "<Esc>", function() finish(false) end, { buffer = buf, silent = true, nowait = true })
  end
  vim.keymap.set("n", "q", function() finish(false) end, { buffer = buf, silent = true, nowait = true })
  vim.cmd("startinsert!")
end

function M.field(title, default, footer, cb)
  text_float({ title=title, default=default, width=76, fallback_prompt=title .. "：", footer=footer }, cb)
end

--- 引导式倒计时选择浮窗（支持快捷档位或自定义分钟/时刻输入）
function M.pick_timer(opts, on_done)
  opts = opts or {}
  if vim.o.columns < 40 or vim.o.lines < 14 then
    vim.ui.input({ prompt = "倒计时（分钟如 30 / 时刻如 15:30，留空不计时）：" }, function(val)
      if val == nil then return end
      local due_at, err = tasks.parse_due(val)
      if err then vim.notify(err, vim.log.levels.WARN, { title = "节序" }); return end
      on_done(due_at)
    end)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].swapfile = false

  local subject = opts.subject and ("  事项：" .. vim.fn.strcharpart(opts.subject, 0, 38)) or ""
  local lines = {
    "",
    subject,
    "",
    "  1  5 分钟（橘红预警）     2  10 分钟（红）",
    "  3  20 分钟（黄）          4  30 分钟（蓝）",
    "  5  60 分钟（蓝）          i  自定义（如 45 / 1.5h / 15:30）",
    "  0  " .. (opts.allow_clear and "清除计时" or "不设倒计时（回车跳过）"),
    "",
    "  Esc / q  取消",
  }
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  local width, height = math.min(58, vim.o.columns - 6), #lines
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    border = "rounded",
    title = " " .. (opts.title or "节序 · 设置计时") .. " ",
    title_pos = "center",
    width = width,
    height = height,
    row = math.max(1, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(1, math.floor((vim.o.columns - width) / 2)),
  })

  local closed = false
  local function quit()
    if closed then return end
    closed = true
    close_win(win)
  end

  local function choose_minutes(mins)
    quit()
    on_done(mins and (os.time() + mins * 60) or nil)
  end

  local function map(lhs, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, silent = true, nowait = true })
  end

  map("q", quit)
  map("<Esc>", quit)
  map("0", function() choose_minutes(nil) end)
  map("<CR>", function() choose_minutes(nil) end)
  map("1", function() choose_minutes(5) end)
  map("2", function() choose_minutes(10) end)
  map("3", function() choose_minutes(20) end)
  map("4", function() choose_minutes(30) end)
  map("5", function() choose_minutes(60) end)
  map("i", function()
    quit()
    text_float({
      title = "节序 · 自定义计时",
      footer = "分钟(30) / 小时(1.5h) / 时刻(15:30) · Enter 确认",
      fallback_prompt = "自定义计时：",
    }, function(raw)
      local due_at, err = tasks.parse_due(raw)
      if err then
        vim.notify(err, vim.log.levels.WARN, { title = "节序" })
        return
      end
      on_done(due_at)
    end)
  end)
end

--- 两步引导式新建任务 / 待办浮窗
function M.add_item(kind, on_created, category)
  local label = kind == "task" and "任务" or "待办"
  if #vim.api.nvim_list_uis() == 0 or vim.o.columns < 36 or vim.o.lines < 10 then
    vim.ui.input({ prompt = label .. "：" }, function(raw)
      local text = vim.trim(raw or "")
      if text == "" then return end
      local ok, err = tasks.add(text, kind, nil, nil, category)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" })
        return
      end
      if on_created then on_created() end
    end)
    return
  end
  text_float({
    title = "节序 · 新建" .. label .. (category and " #" .. category or "") .. " (1/2)",
    footer = "可选 #工作/Qt 内容 · Enter 下一步 · Esc 取消",
    fallback_prompt = label .. "：",
  }, function(raw)
    local text = vim.trim(raw or "")
    if text == "" then return end
    M.pick_timer({
      title = "节序 · 设置计时 (2/2)",
      subject = text,
      allow_clear = false,
    }, function(due_at)
      local ok, err = tasks.add(text, kind, nil, due_at, category)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" })
        return
      end
      if on_created then on_created() end
    end)
  end)
end

return M
