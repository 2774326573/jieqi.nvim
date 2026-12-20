-- A separate scratch window, never change the date, tasks or weather settings.
local M={}
local api=vim.api
local ns=api.nvim_create_namespace("jieqi-festival-preview")
local scenes={
  [0]={"spring_festival","除夕 · 守岁","winter","23:55"},
  {"spring_festival","春节 · 零点烟花","winter","00:08"},
  {"lantern_festival","元宵 · 长街灯市","winter"},
  {"qingming","清明 · 柳巷听雨","spring","15:00"},
  {"dragon_boat","端午 · 龙舟竞渡","summer","15:00"},
  {"qixi","七夕 · 星河乞巧","summer"},
  {"mid_autumn","中秋 · 月下桂香","autumn"},
  {"double_ninth","重阳 · 登高赏菊","autumn","15:00"},
  {"winter_solstice","冬至 · 围炉煮饺","winter"},
  {"new_year","元旦 · 钟楼焰火","winter"},
  {"valentines","情人节 · 灯桥花影","winter"},
  {"labor_day","劳动节 · 晴日林荫","spring","15:00"},
  {"halloween","万圣节 · 南瓜小巷","autumn"},
  {"christmas","圣诞节 · 雪夜松灯","winter"},
}
local active
function M.names()
  local names={}
  for _,s in ipairs(scenes) do names[#names+1]=s[1] end
  return names
end
function M.open(arg,enabled,year)
  local index=1
  if arg=="除夕" then index=0
  elseif arg and arg~="" then
    index=nil
    for i,s in ipairs(scenes) do
      if s[1]==arg or s[2]:match("^%S+")==arg then index=i;break end
    end
    if not index then vim.notify("未知节日，可用 Tab 补全",vim.log.levels.WARN);return end
  end
  if vim.o.columns<36 or vim.o.lines<17 then
    vim.notify("请放大窗口再预览节日",vim.log.levels.WARN);return
  end
  if active and api.nvim_win_is_valid(active) then api.nvim_win_close(active,true) end
  local canvas=require("jieqi.canvas")
  local landscape=require("jieqi.landscape")
  local dates=require("jieqi.dates")
  local today=require("jieqi").current_date()
  local lunar=dates.lunar_year(today)
  local spring_year=lunar and dates.festival(today)~="spring_festival" and lunar+1 or dates.parse(today)
  local year_label=require("jieqi.calendar").year_label
  local buf=api.nvim_create_buf(false,true)
  vim.bo[buf].bufhidden="wipe"
  vim.bo[buf].filetype="jieqi_festival_preview"
  vim.bo[buf].modifiable=false
  local function geometry()
    local w=math.min(vim.o.columns-4,math.floor((vim.o.lines-5)*3.43))
    local h=math.min(vim.o.lines-5,math.max(12,math.floor(w/3.43+.5)))
    local title=scenes[index][2]
    if year then
      title=("%04d · %s迎%s"):format(year,year_label(year),year_label(year+1))
    elseif index==0 then
      title=title.." · "..year_label(spring_year-1).."迎"..year_label(spring_year)
    elseif index==1 then
      title=title.." · "..year_label(spring_year)
    end
    return {relative="editor",width=w,height=h,col=math.floor((vim.o.columns-w-2)/2),
      row=math.max(0,math.floor((vim.o.lines-h-3)/2)),border="rounded",style="minimal",
      title=" "..title.." ",title_pos="center",
      footer=w>52 and " h/l 切换  ·  空格 暂停  ·  r 重播  ·  q 关闭 " or " h/l 切换  q 关闭 ",footer_pos="center"}
  end
  local win=api.nvim_open_win(buf,true,geometry())
  active=win
  local timer=assert(vim.uv.new_timer())
  api.nvim_win_set_hl_ns(win,ns)
  local dash={buf=buf,win=win,lines={}}
  local elapsed,started,offset=0,nil,nil
  local queued=false
  local transition={}
  local function time()
    return elapsed+(started and (vim.uv.hrtime()-started)/1e9 or 0)
  end
  local function draw()
    if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win)~=buf then return end
    if year then
      local view=require("jieqi.festival_cycle").year_end(year)
      canvas.draw(dash,"winter",ns,nil,time(),nil,view,offset,nil,enabled and transition or nil)
      return
    end
    local id,_,season,clock=unpack(scenes[index])
    local light=landscape.light(season,clock or "21:25")
    local v={id=id,stage="festival",near=1,day=clock=="15:00" and .62 or .9,international=index>8}
    if id=="spring_festival" then
      v.spring_year=spring_year
      v.stage=index==0 and "setup" or "festival"
      v.cue=index==0 and "vigil" or "midnight"
    end
    canvas.draw(dash,season,ns,index<=8 and id or nil,time(),light,v,offset,nil,enabled and transition or nil)
  end
  local function play()
    started=vim.uv.hrtime()
    local cadence=transition.from and 50 or 100
    timer:start(cadence,cadence,function()
      if queued then return end
      queued=true
      vim.schedule(function()
        queued=false
        if started and api.nvim_win_is_valid(win) and api.nvim_win_get_tabpage(win)==api.nvim_get_current_tabpage() then
          draw()
          if not transition.from and timer:get_repeat()~=100 then timer:set_repeat(100) end
        end
      end)
    end)
  end
  local function select(delta)
    timer:stop()
    if delta==0 then transition={} end
    if year then year=math.max(1,math.min(9998,year+delta))
    else index=(index+delta)%(#scenes+1) end
    elapsed,started,offset=enabled and 0 or 5,nil,require("jieqi.wind").offset()
    api.nvim_win_set_config(win,geometry())
    draw()
    if enabled then play() end
  end
  local function close()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win,true) end
  end
  local function map(key,fn) vim.keymap.set("n",key,fn,{buffer=buf,nowait=true,silent=true}) end
  map("q",close);map("<Esc>",close)
  map("h",function() select(-1) end);map("<Left>",function() select(-1) end)
  map("l",function() select(1) end);map("<Right>",function() select(1) end)
  map("r",function() select(0) end)
  map("<Space>",function()
    if not enabled then return end
    if started then elapsed=time();started=nil;timer:stop() else play() end
  end)
  local resize=api.nvim_create_autocmd("VimResized",{callback=function()
    if not api.nvim_win_is_valid(win) then return true end
    if vim.o.columns<36 or vim.o.lines<17 then close();return true end
    api.nvim_win_set_config(win,geometry());draw()
  end})
  api.nvim_create_autocmd("BufWipeout",{buffer=buf,once=true,callback=function()
    started=nil
    if not timer:is_closing() then timer:stop();timer:close() end
    pcall(api.nvim_del_autocmd,resize)
    if active==win then active=nil end
  end})
  select(0)
  return win
end
return M
