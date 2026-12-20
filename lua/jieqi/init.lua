local M = {}
local dates,palette = require("jieqi.dates"),require("jieqi.palette")
local s
local prefix = "jieqi-"
local function scheme(id) return prefix .. id:gsub("_","-") end
local function notify(text, level) vim.notify(text,level or vim.log.levels.INFO,{title="节序"}) end
function M.plan(iso, opts)
  opts = opts or {}
  local festival = dates.festival(iso)
  local events = dates.events(iso,opts.events)
  if festival then return scheme(festival),festival,events end
  for _,e in ipairs(events) do
    if e.theme and palette.themes[e.theme] then return scheme(e.theme),nil,events end
  end
  return opts.default_theme or "jieqi-night",nil,events
end
local function today() return dates.today(s.opts.timezone) end
local function set_theme(name)
  if vim.g.colors_name == name then return true end
  s.applying = true
  local ok,err = pcall(vim.api.nvim_cmd,{cmd="colorscheme",args={name}},{})
  s.applying = false
  if not ok then notify(tostring(err),vim.log.levels.WARN) end
  return ok
end
local function current_date()
  if not s then return dates.today("china") end
  if s.date_provider then return s.date_provider() end
  return today()
end
M.current_date = current_date
function M.check_due()
  if not s then return end
  local ok_tasks, tasks = pcall(require, "jieqi.tasks")
  if not ok_tasks then return end
  local alarm = require("jieqi.alarm")
  local now = os.time()
  local due = tasks.check_due(now)
  local skip = {}
  if due and #due > 0 then
    alarm.notify_due(due)
    for _, it in ipairs(due) do
      skip[tostring(it.due_at or 0) .. ":" .. tostring(it.text or "")] = true
    end
  end
  local summary = tasks.summary(nil, now)
  local reminders = alarm.collect_reminders(summary, now, skip)
  if #reminders > 0 then
    alarm.notify_reminders(reminders)
  end
  if s.opts.reminders then
    require("jieqi.popup").sync_sticky(M.context(), { now = now })
  end
  if package.loaded["jieqi.list"] then require("jieqi.list").redraw() end
  if package.loaded["jieqi.welcome"] then
    local ok_w, welcome = pcall(require, "jieqi.welcome")
    if ok_w and welcome.refresh_dashboard then welcome.refresh_dashboard() end
  end
end
function M.refresh(force)
  if not s then return end
  local date = current_date()
  if not force and s.last_date == date then return end
  local changed = s.last_date and s.last_date ~= date
  s.last_date = date
  require("jieqi.tasks").archive_before(date, function(count, err)
    if not count then
      notify("归档未完成，原清单已保留。按 r 重试。 " .. tostring(err), vim.log.levels.WARN)
    elseif count > 0 and package.loaded["jieqi.list"] then
      require("jieqi.list").redraw()
    end
  end)
  if s.auto then set_theme(M.plan(date,s.opts)) end
  if package.loaded["jieqi.list"] then require("jieqi.list").redraw() end
  if s.opts.reminders then require("jieqi.popup").maybe(M.context()) end
  if changed then vim.api.nvim_exec_autocmds("User",{pattern="JieqiDateChanged",modeline=false}) end
end
function M.context()
  local date = current_date()
  local name,festival,events = M.plan(date,s.opts)
  return { date=date, recommended=name, festival=festival, events=events, config=s.opts, auto=s.auto }
end
local function theme_command(args)
  local arg = args.args
  if arg == "auto" then s.auto=true; M.refresh(true); return end
  if arg == "status" or arg == "" then
    local c=M.context()
    notify(("%s · %s · 当前 %s"):format(c.date,c.auto and "自动" or "手动",
      vim.g.colors_name or "(默认)"))
    return
  end
  if arg == "off" then s.auto=false; set_theme(s.opts.default_theme); return end
  local id = arg:gsub("^jieqi%-",""):gsub("-","_")
  if not palette.themes[id] then notify("未知主题："..arg,vim.log.levels.WARN);return end
  if set_theme(scheme(id)) then s.auto=false end
end
local function complete(lead)
  local names={"auto","off","status"}
  for _,id in ipairs(palette.order) do names[#names+1]=id end
  return vim.tbl_filter(function(x) return x:sub(1,#lead) == lead end,names)
end
local function validate(opts)
  assert(opts.timezone=="china" or opts.timezone=="local","timezone 只能是 china 或 local")
  assert(type(opts.default_theme)=="string" and opts.default_theme~="","需要一个有效 default_theme")
  assert(type(opts.auto)=="boolean","auto 必须是布尔值")
  assert(type(opts.editor_themes)=="boolean","editor_themes 必须是布尔值")
  assert(type(opts.welcome)=="boolean","welcome 必须是布尔值")
  assert(type(opts.reminders)=="boolean" and type(opts.show_important_titles)=="boolean","浮窗开关必须是布尔值")
  assert(type(opts.reminder_ms)=="number" and opts.reminder_ms%1==0 and opts.reminder_ms>=500
    and opts.reminder_ms<=60000,"reminder_ms 必须是 500–60000 的整数")
  assert(type(opts.events)=="table" and vim.islist(opts.events),"events 必须是数组")
  assert(type(opts.upcoming_days)=="number" and opts.upcoming_days%1==0 and opts.upcoming_days>=0
      and opts.upcoming_days<=60,"upcoming_days 必须是 0–60 的整数")
  if opts.date_provider ~= nil then assert(type(opts.date_provider)=="function","date_provider 必须是函数") end
  for _,e in ipairs(opts.events) do
    assert(type(e)=="table" and type(e.name)=="string" and e.name~="" and not e.name:find("[\r\n]"),"亲友日期缺少单行名称")
    local keys = (e.date and 1 or 0)+(e.lunar and 1 or 0)+(e.on and 1 or 0)
    assert(keys==1,"亲友日期只填 date、lunar、on 其中一项")
    if e.date then assert(type(e.date)=="string" and dates.parse("2000-"..e.date),"date 应为有效 MM-DD") end
    if e.on then assert(dates.parse(e.on),"on 应为有效 YYYY-MM-DD") end
    if e.lunar then
      local m,d
      if type(e.lunar)=="string" then m,d=e.lunar:match("^(%d%d)%-(%d%d)$") end
      assert(m and tonumber(m)>=1 and tonumber(m)<=12 and tonumber(d)>=1 and tonumber(d)<=30,
        "lunar 应为有效农历 MM-DD")
    end
    if e.art then
      assert(type(e.art)=="table" and vim.islist(e.art) and #e.art<=10,"art 最多 10 行")
      for _,line in ipairs(e.art) do assert(type(line)=="string" and not line:find("[\r\n]") and #line<=300,"art 每行不超过 300 字节") end
    end
    if e.theme then assert(palette.themes[e.theme],"亲友事件主题不存在") end
  end
end
function M.setup(opts)
  assert(vim.fn.has("nvim-0.10")==1,"节序需要 Neovim 0.10 或更新")
  opts = vim.tbl_extend("force",{ auto=true, reminders=true, reminder_ms=6500, show_important_titles=true, timezone="china", default_theme="jieqi-night",
    editor_themes=true,events={},upcoming_days=14,welcome=true },opts or {})
  validate(opts)
  if s and s.timer then s.timer:stop(); s.timer:close() end
  s={ opts=opts, auto=opts.editor_themes and opts.auto, date_provider=opts.date_provider }
  -- A file session can show its daily reminder before Snacks is attached.
  if vim.g.jieqi_international==nil then
    local saved=require("jieqi.state").read("welcome")
    if saved and type(saved.international)=="boolean" then
      vim.g.jieqi_international=saved.international and 1 or 0
    end
  end
  require("jieqi.popup").reset()
  local ag=vim.api.nvim_create_augroup("JieqiTheme",{clear=true})
  vim.api.nvim_create_autocmd("ColorScheme",{group=ag,callback=function()
    if not s.applying then s.auto=false end
  end})
  local function update_and_remind()
    M.refresh()
    if s.opts.reminders then
      local popup = require("jieqi.popup")
      popup.maybe(M.context())
      popup.sync_sticky(M.context())
    end
  end
  vim.api.nvim_create_autocmd({"FocusGained","VimResume","BufEnter","InsertLeave","CmdlineLeave"},{group=ag,
    callback=function() vim.schedule(update_and_remind) end})
  s.timer=assert(vim.uv.new_timer())
  s.timer:start(15000,15000,vim.schedule_wrap(function()
    M.refresh()
    M.check_due()
  end))
  vim.api.nvim_create_autocmd("VimLeavePre",{group=ag,once=true,callback=function()
    if s.timer then s.timer:stop();s.timer:close();s.timer=nil end
  end})
  if opts.editor_themes then
    vim.api.nvim_create_user_command("JieqiTheme",theme_command,{nargs="?",complete=complete,force=true})
  else
    pcall(vim.api.nvim_del_user_command,"JieqiTheme")
  end
  vim.api.nvim_create_user_command("JieqiDate",function(a)
    if not dates.parse(a.args) then notify("请输入有效 YYYY-MM-DD",vim.log.levels.WARN);return end
    local target=M.plan(a.args,s.opts)
    notify(require("jieqi.calendar").date_label(a.args).." → "..target)
  end,{nargs=1,force=true})
  vim.api.nvim_create_user_command("JieqiHistory",function(a)
    require("jieqi.archive").open(a.args)
  end,{nargs="*",force=true,desc="节序：查询完成记录，支持关键词、#分类、日期、任务/待办和 !"})
  vim.api.nvim_create_user_command("JieqiList",function() require("jieqi.list").open() end,{force=true})
  vim.api.nvim_create_user_command("JieqiAdd",function(a)
    local kind = vim.trim(a.args or ""):lower() == "todo" and "todo" or "task"
    require("jieqi.prompt").add_item(kind, function()
      if package.loaded["jieqi.list"] then require("jieqi.list").redraw() end
      if package.loaded["jieqi.welcome"] then
        local ok_w, welcome = pcall(require, "jieqi.welcome")
        if ok_w and welcome.refresh_dashboard then welcome.refresh_dashboard() end
      end
    end)
  end,{nargs="?",complete=function() return {"task","todo"} end,force=true})
  vim.api.nvim_create_user_command("JieqiInfo",function() require("jieqi.popup").show(M.context(),true) end,{force=true})
  vim.api.nvim_create_user_command("JieqiFocus",function() require("jieqi.popup").focus(M.context()) end,{force=true})
  vim.api.nvim_create_user_command("JieqiWelcome",function() require("jieqi.list").open("welcome") end,{force=true})
  if opts.welcome then
    vim.api.nvim_create_autocmd("VimEnter",{group=ag,once=true,callback=function()
      vim.schedule(function()
        local buf=vim.api.nvim_get_current_buf()
        if #vim.api.nvim_list_uis()>0 and vim.fn.argc()==0 and vim.bo[buf].buftype==""
          and not vim.bo[buf].modified and vim.api.nvim_buf_get_name(buf)==""
          and vim.api.nvim_buf_line_count(buf)==1
          and vim.api.nvim_buf_get_lines(buf,0,1,false)[1]=="" then
          require("jieqi.list").open("welcome")
        end
      end)
    end})
  end
  M.refresh(true)
end
return M
