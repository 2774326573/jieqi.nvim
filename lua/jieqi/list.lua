local M = {}
local dates, palette, tasks = require("jieqi.dates"), require("jieqi.palette"), require("jieqi.tasks")
local ui = {}
local categories = require("jieqi.category")
local ns = vim.api.nvim_create_namespace("jieqi-list")
local function notify(err) vim.notify(tostring(err), vim.log.levels.WARN, { title = "节序" }) end

local function refresh_views()
  M.redraw()
  if package.loaded["jieqi.welcome"] then
    local ok, welcome = pcall(require, "jieqi.welcome")
    if ok and welcome.refresh_dashboard then welcome.refresh_dashboard() end
  end
  if package.loaded["jieqi.popup"] then
    local ok, popup = pcall(require, "jieqi.popup")
    if ok and popup.sync_sticky then popup.sync_sticky(require("jieqi").context()) end
  end
end

local function format_item_line(item, now)
  local timer = tasks.timer_info(item, now)
  local mark = item.done and "x" or " "
  local suffix = timer and ("  [" .. timer.label .. "]") or ""
  local hl = item.done and "JieqiMuted" or (timer and timer.hl or nil)
  return "  [" .. mark .. "] " .. (item.category and ("#" .. item.category .. "  ") or "") .. item.text .. suffix, hl
end

local function render(state)
  tasks.define_highlights()
  local c = require("jieqi").context()
  local buf = state.buf
  local now = os.time()
  local lines, colors, items = {}, {}, {}
  local function line(text, hl) lines[#lines + 1] = text or ""; if hl then colors[#lines] = hl end end
  local function title(text) line("  " .. text, "JieqiHeading") end
  local function art(draw)
    for _, l in ipairs(draw or {}) do line("  " .. l, "JieqiArt") end
  end
  local function person(event)
    line("  · " .. event.name)
    art(event.art or { "  ╭───╮", "  │ 心 │", "  ╰───╯" })
  end
  local fest = c.festival and palette.themes[c.festival]
  title(state.kind == "welcome" and "节序 · 欢迎" or "节序 · 清单")
  line(("  %s   %s"):format(require("jieqi.calendar").date_label(c.date), c.auto and "自动换色" or "手动锁定"), "JieqiMuted")
  if state.kind=="welcome" then
    local countdown=require("jieqi.calendar").countdown(c.date)
    if countdown then title(countdown) end
  end
  line()
  if fest then title(fest[1]); art(fest[4]) end
  if #c.events > 0 then
    title("今日亲友纪念日")
    for _, e in ipairs(c.events) do person(e) end
  elseif not fest then
    art({ "  ╭────────╮", "       山有四时", "      人有归处", "  ╰────────╯" })
  end
  local list, err = tasks.list()
  line()
  if state.kind == "welcome" then
    title("开始")
    line("  f  打开文件    e  新建缓冲区    l  打开清单")
    line("  r  刷新        q  关闭欢迎页", "JieqiMuted")
    if list then
      local summary = tasks.summary(nil, now)
      if summary and summary.count > 0 then
        line()
        title(("任务 / 待办（%d 项未完成）"):format(summary.count))
        local limit = math.min(6, #summary.items)
        for idx = 1, limit do
          local entry = summary.items[idx]
          local prefix = entry.important and "  ★ " or "  · "
          local suffix = entry.timer and ("  [" .. entry.timer.label .. "]") or ""
          line(prefix .. entry.text .. suffix, entry.timer and entry.timer.hl or nil)
        end
        if #summary.items > limit then
          line(("  ……另有 %d 项（按 l 打开清单）"):format(#summary.items - limit), "JieqiMuted")
        end
      end
    end
  else
    local current, upcoming = c.date, {}
    for _ = 1, c.config.upcoming_days do
      current = dates.next_day(current)
      for _, e in ipairs(dates.events(current, c.config.events)) do
        upcoming[#upcoming + 1] = "  " .. current .. "  " .. e.name
      end
    end
    if #upcoming > 0 then title("近期亲友纪念日"); for _, l in ipairs(upcoming) do line(l) end; line() end
    line("  t  新建任务    a  新建待办    T  设置计时    Enter  切换完成", "JieqiMuted")
    line("  !  标记重要    d  删除当前    D  归档清空已完成", "JieqiMuted")
    line("  c  修改分类    F  筛选分类    H  归档查询    r  刷新    q  关闭", "JieqiMuted")
    if state.category then line("  当前分类  #" .. state.category .. "    R  显示全部", "JieqiHeading") end
    if list then
      local sections = { { "重要事项", false, nil, true }, { "任务", false, "task", false }, { "待办", false, "todo", false }, { "已完成", true } }
      for _, sec in ipairs(sections) do
        line(); title(sec[1])
        local n = 0
        for i, item in ipairs(list) do
          if categories.matches(item.category, state.category) and item.done == sec[2] and (not sec[3] or item.kind == sec[3])
            and (sec[4] == nil or (item.important == true) == sec[4]) then
            local text_line, hl = format_item_line(item, now)
            line(text_line, hl)
            items[#lines] = { index = i, expected = item }; n = n + 1
          end
        end
        if n == 0 then line("  暂无", "JieqiMuted") end
      end
    end
  end
  if err then line("  无法读取本机清单：" .. tostring(err), "DiagnosticError") end
  state.items, state.snapshot = items, list
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for index, hl in pairs(colors) do vim.api.nvim_buf_set_extmark(buf, ns, index - 1, 0, { line_hl_group = hl }) end
end
local function float_size(state)
  local lines=vim.api.nvim_buf_get_lines(state.buf,0,-1,false)
  local width=40
  for _,l in ipairs(lines) do width=math.max(width,vim.fn.strdisplaywidth(l)) end
  width=math.min(width+2,math.max(24,vim.o.columns-8))
  local height=math.min(math.max(#lines,6),math.max(6,vim.o.lines-8))
  return {relative="editor",style="minimal",border="rounded",width=width,height=height,
    row=math.max(0,math.floor((vim.o.lines-height)/2)-1),
    col=math.max(0,math.floor((vim.o.columns-width)/2))}
end
local function fit(state)
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    local ok,cfg=pcall(float_size,state)
    if ok then pcall(vim.api.nvim_win_set_config,state.win,cfg) end
  end
end
function M.redraw()
  for _,state in pairs(ui) do
    if vim.api.nvim_buf_is_valid(state.buf) and vim.api.nvim_buf_is_loaded(state.buf) then
      render(state);fit(state)
    end
  end
end

function M.open(kind)
  kind = kind or "list"
  if ui[kind] and vim.api.nvim_buf_is_valid(ui[kind].buf) then
    local wins=vim.fn.win_findbuf(ui[kind].buf)
    if wins[1] then
      vim.api.nvim_set_current_win(wins[1]);render(ui[kind]);fit(ui[kind]);return
    end
  end
  local buf=vim.api.nvim_create_buf(false,true)
  local state={buf=buf,kind=kind}
  ui[kind]=state
  vim.api.nvim_buf_set_name(buf,kind=="welcome" and "节序·欢迎" or "节序·清单")
  vim.bo[buf].bufhidden="wipe"
  vim.bo[buf].filetype="jieqi"
  if kind=="list" then
    render(state)
    local ok,win=pcall(vim.api.nvim_open_win,buf,true,float_size(state))
    if ok then state.win=win else vim.api.nvim_win_set_buf(vim.api.nvim_get_current_win(),buf) end
  else
    vim.api.nvim_win_set_buf(vim.api.nvim_get_current_win(),buf)
  end
  local function map(key,desc,fn) vim.keymap.set("n",key,fn,{buffer=buf,silent=true,desc="节序："..desc}) end
  map("q","关闭当前节序页",function()
    if state.win and vim.api.nvim_win_is_valid(state.win) then vim.api.nvim_win_close(state.win,true)
    elseif vim.api.nvim_get_current_buf()==buf then vim.cmd("enew") end
  end)
  map("r", "刷新节序页", function() require("jieqi").refresh(true) end)
  if kind == "welcome" then
    map("l", "打开清单", function() M.open("list") end)
    map("e", "新建缓冲区", function() vim.cmd("enew") end)
    map("f", "打开文件", function()
      vim.ui.input({ prompt = "打开文件：", completion = "file" }, function(path)
        if path and path ~= "" then
          vim.api.nvim_cmd({ cmd = "edit", args = { vim.fn.expand(path) }, magic = { bar = false, file = false } }, {})
        end
      end)
    end)
  else
    map("c", "修改分类", function()
      local row = state.items[vim.api.nvim_win_get_cursor(0)[1]]
      if not row then return notify("请将光标移到任务或待办上") end
      local snapshot = state.snapshot
      categories.edit(row.expected.category, function(value)
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local ok, err = tasks.categorize(row.index, snapshot, value)
        if not ok then notify(err) end
        refresh_views()
      end)
    end)
    local function filter(value)
      if not vim.api.nvim_buf_is_valid(buf) then return end
      state.category = value
      render(state)
      fit(state)
    end
    map("F", "筛选分类", function() categories.choose(state.snapshot or {}, filter) end)
    map("R", "显示所有分类", function() filter(nil) end)
    map("d", "删除当前事项", function()
      local row = state.items[vim.api.nvim_win_get_cursor(0)[1]]
      if not row then return notify("请将光标移到任务或待办上") end
      local snapshot = state.snapshot
      require("jieqi.prompt").confirm("删除当前事项？此操作不可撤销", row.expected.text, function()
        local ok, err = tasks.delete(row.index, snapshot)
        if not ok then notify(err) end
        refresh_views()
      end)
    end)
    map("D", "归档并清空已完成", function()
      local snapshot, count, category = state.snapshot, 0, state.category
      for _, item in ipairs(snapshot or {}) do
        if item.done and categories.matches(item.category, category) then count = count + 1 end
      end
      if count == 0 then return notify("没有已完成的事项") end
      require("jieqi.prompt").confirm("归档并清空已完成？",
        ("%s · 共 %d 项，归档后可按 H 查看。"):format(category or "全部分类", count), function()
          tasks.clear_completed(snapshot, function(removed, err)
            if not removed then notify(err) end
            refresh_views()
          end, category)
        end)
    end)
    map("H", "查看完成记录", function() require("jieqi.archive").open(state.category and ("#" .. state.category)) end)
    map("t", "新建任务", function() require("jieqi.prompt").add_item("task", refresh_views, state.category) end)
    map("a", "新建待办", function() require("jieqi.prompt").add_item("todo", refresh_views, state.category) end)
    local function act(fn)
      local row = state.items[vim.api.nvim_win_get_cursor(0)[1]]
      if not row then return end
      local ok, err = fn(row.index, row.expected)
      if not ok then notify(err) end
      refresh_views()
    end
    map("<CR>", "切换完成", function() act(tasks.toggle) end)
    map("!", "切换重要", function() act(tasks.pin) end)
    map("T", "设置计时", function()
      local row = state.items[vim.api.nvim_win_get_cursor(0)[1]]
      if not row then return end
      require("jieqi.prompt").pick_timer({
        title = "节序 · 设置计时",
        subject = row.expected.text,
        allow_clear = true,
      }, function(due_at)
        local ok, err = tasks.set_due(row.index, row.expected, due_at)
        if not ok then notify(err) end
        refresh_views()
      end)
    end)
  end
  for hl, link in pairs({ JieqiArt = "Title", JieqiHeading = "Title", JieqiMuted = "Comment" }) do
    vim.api.nvim_set_hl(0, hl, { link = link, default = true })
  end
  tasks.define_highlights()
  render(state)
  fit(state)
end

return M
