-- Standalone colour data and an optional adapter to Snacks dashboard.
local M = {}
local calendar,weather = require("jieqi.calendar"),require("jieqi.weather")
local palettes = {
  spring = {name="春花轻舞", bg="#142520", fg="#E1EDDB", muted="#A3BCA7", accent="#B3D4A0"},
  summer = {name="萤火纷飞", bg="#10262D", fg="#E0EFEB", muted="#9BBDBD", accent="#87DBCE"},
  autumn = {name="落叶纷飞", bg="#2B211B", fg="#F2E7D1", muted="#C5AD8D", accent="#F2BD72"},
  winter = {name="雪花纷纷", bg="#19232E", fg="#E7EDF4", muted="#A7B9CE", accent="#CFDFEF"},
}
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local namespace = vim.api.nvim_create_namespace("jieqi-welcome")
local painted, boards = {}, {}
local arrival=require("jieqi.arrival")
local air=require("jieqi.wind")
local timer, current, queued
local clock_timer
local focused = true
local sky_mode="auto"
local season_names={spring="春",summer="夏",autumn="秋",winter="冬"}

local function allowed_motion()
  local g=vim.g.jieqi_welcome_motion
  return g~=false and g~=0 and vim.env.NVIM_JIEQI_MOTION~="0"
end
local allowed_international=calendar.international_enabled

local function stop_motion()
  if timer and not timer:is_closing() then timer:stop() end
  if current and current.started then
    current.elapsed=math.min(current.duration,current.elapsed+(vim.uv.hrtime()-current.started)/1e9)
    current.started=nil
  end
  current=nil
end

local function active_board()
  local b=vim.api.nvim_get_current_buf()
  local board=boards[b]
  if board and board.view.win==vim.api.nvim_get_current_win() then return board end
end

-- Keep weather visible behind a popup or in another split on the current tab.
-- Do not change which window owns the dashboard commands or wall clock.
local function motion_board()
  local active=active_board()
  if active then return active end
  if vim.bo.filetype=="jieqi_festival_preview" then return end
  for buf,board in pairs(boards) do
    local win=board.view.win
    if board.continuous and vim.api.nvim_win_is_valid(win)
      and vim.api.nvim_win_get_tabpage(win)==vim.api.nvim_get_current_tabpage()
      and vim.api.nvim_win_get_buf(win)==buf then return board end
  end
end

local function draw_board(board)
  local t
  if allowed_motion() and board.elapsed then
    t=board.elapsed
    if board.started then t=math.min(board.duration,t+(vim.uv.hrtime()-board.started)/1e9) end
  end
  local offset=board.continuous and board.sky_offset or nil
  require("jieqi.canvas").draw(board.view,board.season,namespace,board.festival,t,
    weather.light(board.season),board.scene,offset,board.sky,board.transition)
  return t
end

local function sync_motion()
  local board=motion_board()
  if not (allowed_motion() and board) then stop_motion(); return end
  local sky=board.sky
  local motion=require("jieqi.motion")
  local id=motion.scene_effect(board.season,weather.light(board.season),board.festival,sky) or "arrival"
  if board.scene then id=board.scene.id end
  local continuous=board.scene~=nil or not board.festival or motion.continuous(id,sky)
  if not focused and not continuous then stop_motion(); return end
  if current==board and board.effect==id and board.continuous==continuous then return end
  stop_motion()
  -- An asynchronous forecast can arrive after the character has entered.
  -- Preserve the entrance clock when only the weather layer changes.
  if not board.effect then board.elapsed=0 end
  board.effect,board.continuous=id,continuous
  if continuous and not board.sky_offset then board.sky_offset=air.offset() end
  board.duration=continuous and math.huge or arrival.duration(id)
  if board.elapsed>=board.duration then return end
  current,board.started=board,vim.uv.hrtime()
  timer=timer or assert(vim.uv.new_timer())
  local cadence=continuous and 100 or 75
  timer:start(cadence,cadence,function()
    if queued then return end
    queued=true
    vim.schedule(function()
      queued=false
      if not current or current~=motion_board() or not allowed_motion() then
        stop_motion()
        return
      end
      local t=draw_board(current)
      if t and t>=current.duration then
        stop_motion()
      elseif t and t>1.8 and current.sky and current.festival and not current.scene then
        local kind=current.sky.kind
        local interval=(current.effect=="local_cloud" or kind=="fog" or current.effect=="stars") and 300 or 100
        if timer:get_repeat()~=interval then timer:set_repeat(interval) end
      end
    end)
  end)
end

function M.season(iso)
  local y, month = require("jieqi.dates").parse(iso)
  if not y then return nil end
  if month >= 3 and month <= 5 then return "spring", palettes.spring end
  if month >= 6 and month <= 8 then return "summer", palettes.summer end
  if month >= 9 and month <= 11 then return "autumn", palettes.autumn end
  return "winter", palettes.winter
end

function M.art(iso)
  return root .. "/art/" .. assert(M.season(iso), "Invalid date") .. ".svg"
end

local function theme_window(dashboard, style)
  local win, buf = dashboard.win, dashboard.buf
  local set = function(name, fg, bold)
    vim.api.nvim_set_hl(namespace,name,{fg=fg,bg=style.bg,bold=bold or false})
  end
  for _, item in ipairs({"Normal","NormalFloat","EndOfBuffer","SnacksDashboardNormal"}) do set(item, style.fg) end
  for _, item in ipairs({"SnacksDashboardHeader","SnacksDashboardIcon","SnacksDashboardTitle","SnacksDashboardKey"}) do set(item,style.accent,true) end
  for _, item in ipairs({"SnacksDashboardDesc","SnacksDashboardFooter","SnacksDashboardSpecial"}) do set(item,style.muted) end
  if not painted[win] then
    local previous = vim.api.nvim_get_hl_ns({winid=win})
    painted[win] = {buf=buf, previous=previous==-1 and 0 or previous}
    vim.api.nvim_create_autocmd({"BufWinLeave","BufWipeout"},{buffer=buf,once=true,callback=function()
      local prior = painted[win]
      if prior and prior.buf==buf then
        painted[win]=nil
        if vim.api.nvim_win_is_valid(win) and vim.api.nvim_get_hl_ns({winid=win})==namespace then
          vim.api.nvim_win_set_hl_ns(win,prior.previous)
        end
      end
    end})
  end
  vim.api.nvim_win_set_hl_ns(win,namespace)
end

-- Snacks normally draws item.key in the right column. Supply a text
-- block for display while keeping item.key and item.action for navigation.
local function show_key_first(item)
  if type(item)~="table" or type(item.key)~="string" or item.key=="" or item.text
      or (type(item.desc)~="string" and type(item.desc)~="table") then
    return item
  end
  local label=vim.fn.keytrans(item.key)
  local gap=(" "):rep(math.max(2,4-vim.fn.strdisplaywidth(label)))
  item.text={{label,hl="key"},{gap}}
  if type(item.desc)=="string" then
    item.text[#item.text+1]={item.desc,hl="desc"}
  elseif type(item.desc[1])=="string" then
    item.text[#item.text+1]=item.desc
  else
    vim.list_extend(item.text,item.desc)
  end
  return item
end

local function is_wide(dashboard)
  if not (dashboard and dashboard.win and vim.api.nvim_win_is_valid(dashboard.win)) then
    return false
  end
  local opts = dashboard.opts or {}
  return vim.api.nvim_win_get_width(dashboard.win) >= (opts.width or 60) * 2 + (opts.pane_gap or 4) + 6
end

local function menu_sections(dashboard)
  local presets=vim.deepcopy(dashboard.opts.preset.keys)
  local tools={
    {desc="节序清单",key="t",action=":JieqiList"},
    {desc="天气与动画设置",key="w",action=":JieqiSettings"},
    {desc="打开四季插画",key="i",action=":JieqiArt",padding=1},
  }
  local width,rows=0,{}
  for _,list in ipairs({presets,tools}) do
    for _,item in ipairs(list) do
      if type(item)=="table" and not item.text then
        show_key_first(item)
        if item.text then
          local chunks={}
          for _,chunk in ipairs(item.text) do chunks[#chunks+1]=chunk[1] end
          local text=table.concat(chunks)
          if not text:find("\n",1,true) then
            local cells=vim.api.nvim_strwidth(text)
            width=math.max(width,cells)
            rows[#rows+1]={item=item,cells=cells}
          end
        end
      end
    end
  end
  for _,row in ipairs(rows) do
    local item=row.item
    item.text[#item.text+1]={(" "):rep(width-row.cells)}
    item.align="center"
  end
  presets.gap,presets.padding=1,1
  if is_wide(dashboard) then
    presets.pane=2
    tools.pane=2
  end
  return {presets,tools}
end

local function task_sections(dashboard)
  local tasks = require("jieqi.tasks")
  tasks.define_highlights()
  local summary = tasks.summary()
  if not summary or summary.count == 0 or not summary.items or #summary.items == 0 then
    return {}
  end
  local pane = is_wide(dashboard) and 2 or nil
  local rows = {
    {
      text = { { ("任务 / 待办（%d 项未完成）"):format(summary.count), hl = "title" } },
      align = "center",
      padding = 1,
      pane = pane,
    },
  }
  local limit = math.min(6, #summary.items)
  for i = 1, limit do
    local entry = summary.items[i]
    local prefix = entry.important and "★ " or "· "
    local text = vim.fn.strcharpart(entry.text, 0, 28)
    if vim.fn.strchars(entry.text) > 28 then text = text .. "…" end
    local suffix = entry.timer and ("  [" .. entry.timer.label .. "]") or ""
    rows[#rows + 1] = {
      text = { { prefix .. text .. suffix, hl = entry.timer and entry.timer.hl or "desc" } },
      align = "center",
      action = ":JieqiList",
      pane = pane,
    }
  end
  if #summary.items > limit then
    rows[#rows + 1] = {
      text = { { ("……另有 %d 项（按 t 打开清单）"):format(#summary.items - limit), hl = "footer" } },
      align = "center",
      action = ":JieqiList",
      pane = pane,
    }
  end
  rows[#rows].padding = 1
  return rows
end

function M.sections()
  return {
    function(dashboard)
      -- File sessions can register commands without loading dashboard scenes.
      local cycle=require("jieqi.festival_cycle")
      local c=require("jieqi").context()
      local season,style=M.season(c.date)
      -- Snacks rebuilds the dashboard each second. Keep the playhead on the buffer.
      local board=boards[dashboard.buf] or {transition={}}
      boards[dashboard.buf]=board
      board.view,board.season,board.festival=dashboard,season,c.festival
      theme_window(dashboard,style)
      local clock,t=weather.clock()
      boards[dashboard.buf].clock=clock
      local zone=c.config and c.config.timezone
      local calendar_t=zone=="china" and os.date("!%H:%M",os.time()+28800)
        or (zone=="local" and os.date("%H:%M")) or t
      boards[dashboard.buf].scene=cycle.view(c.date,calendar_t,c.festival)
      local scene=boards[dashboard.buf].scene
      local clock_text=clock
      if vim.g.jieqi_shichen==1 then
        clock_text=clock_text.." · "..require("jieqi.landscape").shichen(t)
      end
      local title=season=="summer" and not weather.light(season).dark and "夏日飞鸟" or style.name
      if scene and scene.id=="zodiac" then title="岁末烟花" end
      local head={"节 序",title,calendar.date_label(c.date),calendar.lunar_label(c.date)}
      local countdown=calendar.countdown(c.date)
      if countdown then head[#head+1]=countdown end
      head[#head+1]=clock_text
      local padding=countdown and 1 or 2
      local wide=is_wide(dashboard)
      if not wide then
        for _, line in ipairs(calendar.week(c.date)) do head[#head+1]=line end
      end
      if not wide then
        for _, line in ipairs(weather.lines()) do head[#head+1]=line end
      end
      local international=allowed_international() and require("jieqi.international")
      local intl_day=international and international.match(c.date) or nil
      local has_trad_scene=c.festival~=nil or scene~=nil
      if not has_trad_scene and intl_day then
        boards[dashboard.buf].scene=international.view(c.date,calendar_t)
        scene=boards[dashboard.buf].scene
      end
      -- Keep dedicated holiday artwork intact. The two winter illustrations
      -- have their own outdoor masks for local weather.
      local special=scene and scene.id or c.festival
      board.sky=nil
      if not special or special=="winter_solstice" or special=="christmas" then
        board.sky=weather.sky(sky_mode)
        if board.sky then head[2]=season_names[season].." · "..board.sky.title end
      end
      if c.festival then
        local fest=require("jieqi.palette").themes[c.festival]
        head[#head+1]=fest[1]..(intl_day and (" · "..intl_day.name) or "")
      elseif scene and scene.international then
        head[#head+1]=scene.label
      elseif scene and scene.cue then
        local cue_title=scene.cue=="midnight" and "跨年烟花 · 开门爆竹" or "除夕守岁"
        head[#head+1]=cue_title..(intl_day and (" · "..intl_day.name) or "")
      elseif scene then
        local stitle=cycle.title(scene)
        if stitle then head[#head+1]=stitle..(intl_day and (" · "..intl_day.name) or "") end
      elseif intl_day then
        head[#head+1]=intl_day.label
      end
      local names={}
      for i=1,math.min(#c.events,2) do names[#names+1]=vim.fn.strcharpart(c.events[i].name,0,16) end
      if #names>0 then head[#head+1]="纪念日："..table.concat(names,"、") end
      if wide then
        return {
          {header="公历月历\n"..table.concat(calendar.month(c.date),"\n"),pane=1,padding=2},
          {header=table.concat(head,"\n"),pane=1,padding=padding},
          {header="天气\n"..table.concat(weather.lines(),"\n"),pane=1,padding=2},
        }
      end
      return {header=table.concat(head,"\n"),padding=padding}
    end,
    menu_sections,
    task_sections,
    {section="startup",enabled=function() return pcall(require,"lazy.stats") end},
  }
end

function M.attach(snacks)
  snacks.config.dashboard.sections=M.sections()
  local group=vim.api.nvim_create_augroup("JieqiSnacksWelcome",{clear=true})
  local function redraw()
    if motion_board() then snacks.dashboard.update() end
  end
  M.refresh_dashboard = redraw
  local function stop_clock()
    if clock_timer and not clock_timer:is_closing() then clock_timer:stop() end
  end
  local function sync_clock()
    local board=active_board()
    if not focused or not board then stop_clock(); return end
    if board.clock~=weather.clock() then redraw() end
    clock_timer=clock_timer or assert(vim.uv.new_timer())
    if not clock_timer:is_active() then
      clock_timer:start(1000,1000,vim.schedule_wrap(function()
        local active=active_board()
        if not focused or not active then stop_clock(); return end
        weather.refresh(redraw) -- retry after a failed fetch once S.next_at passes
        if active.clock~=weather.clock() then redraw() end
      end))
    end
  end
  -- Only an explicit switch back on replays a finished entrance.
  local function set_motion(enabled)
    vim.g.jieqi_welcome_motion=enabled and 1 or 0
    local board=motion_board()
    if board then
      if enabled then board.effect=nil end
      redraw()
    end
    sync_motion()
  end
  local saved=require("jieqi.state").read("welcome")
  if saved and type(saved.motion)=="boolean" and vim.g.jieqi_welcome_motion==nil then
    vim.g.jieqi_welcome_motion=saved.motion and 1 or 0
  end
  if saved and saved.shichen==true and vim.g.jieqi_shichen==nil then vim.g.jieqi_shichen=1 end
  sky_mode=saved and saved.sky=="season" and "season" or "auto"
  local function set_sky(mode)
    if mode~="auto" and mode~="season" then return nil,"请选择 auto 或 season" end
    local state=require("jieqi.state")
    local prefs=state.read("welcome") or {}
    prefs.sky=mode
    local ok,err=state.write("welcome",prefs)
    if not ok then return nil,err end
    sky_mode=mode
    redraw()
    return true
  end
  vim.api.nvim_create_user_command("JieqiSky",function(args)
    local ok,err=set_sky(args.args)
    if not ok then vim.notify(err,vim.log.levels.WARN) end
  end,{nargs=1,force=true,complete=function() return {"auto","season"} end})
  weather.commands(redraw)
  vim.api.nvim_create_user_command("JieqiSettings",function()
    require("jieqi.settings").open({
      redraw=redraw, motion=allowed_motion,
      shichen=function() return vim.g.jieqi_shichen==1 end,
      set_shichen=function(value)
        vim.g.jieqi_shichen=value and 1 or 0
        redraw()
      end,
      international=allowed_international,
      set_international=function(value)
        vim.g.jieqi_international=value and 1 or 0
        redraw()
      end,
      set_motion=set_motion,
      sky=function() return sky_mode end, set_sky=set_sky,
    })
  end,{force=true})
  vim.api.nvim_create_user_command("JieqiFestival",function(args)
    require("jieqi.festival_preview").open(args.args,allowed_motion())
  end,{nargs="?",force=true,complete=function() return require("jieqi.festival_preview").names() end})
  vim.api.nvim_create_user_command("JieqiZodiac",function(args)
    local year=args.args=="" and require("jieqi.dates").parse(require("jieqi").context().date)
      or tonumber(args.args:match("^%d%d%d%d$"))
    if not year or year<1 or year>9998 then
      vim.notify("请输入四位年份，例如 :JieqiZodiac 2026",vim.log.levels.WARN)
      return
    end
    require("jieqi.festival_preview").open("",allowed_motion(),year)
  end,{nargs="?",force=true})
  vim.api.nvim_create_user_command("JieqiCalendar",function()
    local date=require("jieqi").context().date
    local lines={calendar.date_label(date),calendar.lunar_label(date)}
    local countdown=calendar.countdown(date)
    if countdown then lines[#lines+1]=countdown end
    lines[#lines+1]=""
    vim.list_extend(lines,calendar.month(date))
    local width=20
    for _,line in ipairs(lines) do width=math.max(width,vim.fn.strdisplaywidth(line)) end
    width=math.min(width+2,math.max(20,vim.o.columns-6))
    local height=math.min(#lines,math.max(6,vim.o.lines-6))
    local buf=vim.api.nvim_create_buf(false,true)
    vim.bo[buf].bufhidden="wipe"
    vim.api.nvim_buf_set_lines(buf,0,-1,false,lines)
    vim.bo[buf].modifiable=false;vim.bo[buf].modified=false
    vim.api.nvim_open_win(buf,true,{relative="editor",style="minimal",border="rounded",
      width=width,height=height,
      row=math.max(0,math.floor((vim.o.lines-height)/2)-1),
      col=math.max(0,math.floor((vim.o.columns-width)/2))})
    vim.keymap.set("n","q",function() vim.api.nvim_win_close(0,true) end,{buffer=buf,silent=true})
    vim.keymap.set("n","<Esc>",function() vim.api.nvim_win_close(0,true) end,{buffer=buf,silent=true})
  end,{force=true})
  vim.api.nvim_create_autocmd("BufWipeout",{group=group,callback=function(event)
    boards[event.buf]=nil
  end})
  vim.api.nvim_create_autocmd("User",{group=group,pattern="SnacksDashboardUpdatePost",callback=function()
    sync_motion()
    for buf,board in pairs(boards) do
      if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_win_is_valid(board.view.win)
        and vim.api.nvim_win_get_buf(board.view.win)==buf then
        draw_board(board)
        -- A shorter window can retain the old scroll offset and hide the year.
        -- Re-anchor once on resize, never during ordinary clock redraws.
        local height=vim.api.nvim_win_get_height(board.view.win)
        if board.height~=height and active_board()==board and vim.fn.line(".")<=height then
          vim.fn.winrestview({topline=1})
        end
        board.height=height
      end
    end
    sync_clock()
    if active_board() then
      weather.refresh(redraw)
      weather.sync_time(redraw)
    end
  end})
  vim.api.nvim_create_autocmd("CursorHold",{group=group,callback=function()
    if active_board() then
      weather.refresh(redraw)
      weather.sync_time(redraw)
    end
  end})
  vim.api.nvim_create_autocmd({"WinEnter","BufEnter"},{group=group,callback=function()
    vim.schedule(function() sync_motion(); sync_clock() end)
  end})
  vim.api.nvim_create_autocmd({"WinLeave","BufLeave","FocusLost"},{group=group,callback=function(event)
    if event.event=="FocusLost" then focused=false end
    if not current or not current.continuous then stop_motion() end
    stop_clock()
  end})
  vim.api.nvim_create_autocmd("FocusGained",{group=group,callback=function()
    focused=true; vim.schedule(function() sync_motion(); sync_clock() end)
  end})
  vim.api.nvim_create_autocmd("VimLeavePre",{group=group,callback=function()
    stop_motion()
    if timer and not timer:is_closing() then timer:close() end
    timer=nil
    stop_clock()
    if clock_timer and not clock_timer:is_closing() then clock_timer:close() end
    clock_timer=nil
  end})
  vim.api.nvim_create_user_command("JieqiMotion",function()
    set_motion(not allowed_motion())
  end,{force=true})
  vim.api.nvim_create_autocmd("User",{group=group,pattern="JieqiDateChanged",callback=function()
    if vim.bo.filetype=="snacks_dashboard" then snacks.dashboard.update() end
  end})
  vim.api.nvim_create_user_command("JieqiArt",function()
    local path=M.art(require("jieqi").context().date)
    local _,err=vim.ui.open(path)
    if err then vim.notify(err,vim.log.levels.WARN,{title="节序插画"}) end
  end,{force=true})
  vim.api.nvim_create_user_command("JieqiWelcome",function()
    if vim.bo.filetype=="snacks_dashboard" then snacks.dashboard.update(); return end
    -- Open a full page without replacing a working (possibly modified) buffer.
    vim.cmd.tabnew()
    snacks.dashboard.open({win=0,buf=0})
  end,{force=true})
end
return M

