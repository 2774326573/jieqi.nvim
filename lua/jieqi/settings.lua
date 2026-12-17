local M={}
local weather,state,alarm=require("jieqi.weather"),require("jieqi.state"),require("jieqi.alarm")
local open_win

function M.open(opts)
  if open_win and vim.api.nvim_win_is_valid(open_win) then
    vim.api.nvim_set_current_win(open_win)
    return
  end
  if vim.o.columns<28 or vim.o.lines<16 then
    vim.notify("请放大终端窗口后再打开设置",vim.log.levels.WARN,{title="节序设置"})
    return
  end
  local buf=vim.api.nvim_create_buf(false,true)
  vim.bo[buf].bufhidden="wipe"
  local width,height=math.min(58,vim.o.columns-6),14
  local win=vim.api.nvim_open_win(buf,true,{
    relative="editor",style="minimal",border="rounded",title=" 节序 · 设置 ",title_pos="center",
    width=width,height=height,row=math.floor((vim.o.lines-height)/2)-1,col=math.floor((vim.o.columns-width)/2),
  })
  open_win=win
  local function redraw()
    if not vim.api.nvim_buf_is_valid(buf) then return end
    local place,enabled=weather.location()
    local lines={"","  城市："..(place or "未配置").."    天气："..(enabled and "开" or "关"),
      "  欢迎页动画："..(opts.motion() and "开" or "关").."    十二时辰："..(opts.shichen() and "开" or "关"),
      "  国际节日："..((not opts.international or opts.international()) and "开" or "关").."    到期铃声："..alarm.label(),
      "  周期提醒："..alarm.interval_label(),
      "  天气动效："..(opts.sky()=="season" and "四季原景" or "跟随当地天气"),
      "  c  选择城市       x  开关天气",
      "  u  刷新天气       a  开关动画",
      "  s  十二时辰       g  开关国际节日",
      "  b  切换铃声       B  试听铃声",
      "  p  提醒节奏       q  关闭设置",
      "  v  当地天气 / 四季原景（自动保存）"}
    vim.bo[buf].modifiable=true
    vim.api.nvim_buf_set_lines(buf,0,-1,false,lines)
    vim.bo[buf].modifiable=false
  end
  local function close()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win,true) end
    opts.redraw()
  end
  local function problem(err) vim.notify(tostring(err or "无法保存设置"),vim.log.levels.WARN,{title="节序设置"}) end
  local function map(k,fn) vim.keymap.set("n",k,fn,{buffer=buf,silent=true,nowait=true}) end
  map("q",close);map("<Esc>",close)
  map("c",function()
    close()
    vim.ui.input({prompt="天气城市：",default=weather.location() or ""},function(city)
      if city and vim.trim(city)~="" then weather.choose(city,opts.redraw) end
    end)
  end)
  map("x",function()
    local ok,err=weather.toggle(opts.redraw)
    if not ok then problem(err) end
    redraw()
  end)
  map("u",function() weather.refresh(opts.redraw,true) end)
  map("a",function()
    if vim.env.NVIM_JIEQI_MOTION=="0" then problem("启动环境已强制禁用动画");return end
    local value=not opts.motion()
    local saved=state.read("welcome") or {}
    saved.motion=value
    local ok,err=state.write("welcome",saved)
    if not ok then problem(err);return end
    opts.set_motion(value)
    redraw()
  end)
  map("v",function()
    local ok,err=opts.set_sky(opts.sky()=="season" and "auto" or "season")
    if not ok then problem(err);return end
    redraw()
  end)
  map("s",function()
    local value=not opts.shichen()
    local saved=state.read("welcome") or {}
    saved.shichen=value
    local ok,err=state.write("welcome",saved)
    if not ok then problem(err);return end
    opts.set_shichen(value)
    redraw()
  end)
  map("g",function()
    if not opts.international or not opts.set_international then return end
    local value=not opts.international()
    local saved=state.read("welcome") or {}
    saved.international=value
    local ok,err=state.write("welcome",saved)
    if not ok then problem(err);return end
    opts.set_international(value)
    redraw()
  end)
  map("b",function()
    local next_mode,err=alarm.cycle()
    if not next_mode then problem(err);return end
    redraw()
  end)
  map("B",function()
    alarm.play()
  end)
  map("p",function()
    local next_iv,err=alarm.cycle_interval()
    if not next_iv then problem(err);return end
    redraw()
  end)
  redraw()
end
return M
