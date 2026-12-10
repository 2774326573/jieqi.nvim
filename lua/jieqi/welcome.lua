-- Standalone colour data and an optional adapter to Snacks dashboard.
local M = {}
local palettes = {
  spring = {name="春 · 柳岸初晴", bg="#142520", fg="#E1EDDB", muted="#A3BCA7", accent="#B3D4A0"},
  summer = {name="夏 · 荷风入夜", bg="#10262D", fg="#E0EFEB", muted="#9BBDBD", accent="#87DBCE"},
  autumn = {name="秋 · 林间金叶", bg="#2B211B", fg="#F2E7D1", muted="#C5AD8D", accent="#F2BD72"},
  winter = {name="冬 · 梅雪归山", bg="#19232E", fg="#E7EDF4", muted="#A7B9CE", accent="#CFDFEF"},
}
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local namespace = vim.api.nvim_create_namespace("jieqi-welcome")
local painted, boards = {}, {}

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

function M.sections()
  return {
    function(dashboard)
      local c=require("jieqi").context()
      local season,style=M.season(c.date)
      boards[dashboard.buf]={ view=dashboard, season=season }
      theme_window(dashboard,style)
      local head={"节 序",style.name,c.date}
      if c.festival then
        local fest=require("jieqi.palette").themes[c.festival]
        head[#head+1]=fest[1]
      end
      local names={}
      for i=1,math.min(#c.events,2) do names[#names+1]=vim.fn.strcharpart(c.events[i].name,0,16) end
      if #names>0 then head[#head+1]="纪念日："..table.concat(names,"、") end
      return {header=table.concat(head,"\n"),padding=2}
    end,
    {section="keys",gap=1,padding=1},
    {desc="节序清单",key="t",action=":JieqiList"},
    {desc="打开四季插画",key="i",action=":JieqiArt",padding=1},
    {section="startup",enabled=function() return pcall(require,"lazy.stats") end},
  }
end

function M.attach(snacks)
  snacks.config.dashboard.sections=M.sections()
  local group=vim.api.nvim_create_augroup("JieqiSnacksWelcome",{clear=true})
  vim.api.nvim_create_autocmd("BufWipeout",{group=group,callback=function(event)
    boards[event.buf]=nil
  end})
  vim.api.nvim_create_autocmd("User",{group=group,pattern="SnacksDashboardUpdatePost",callback=function()
    for buf,board in pairs(boards) do
      if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_win_is_valid(board.view.win)
        and vim.api.nvim_win_get_buf(board.view.win)==buf then
        require("jieqi.canvas").draw(board.view,board.season,namespace)
      end
    end
  end})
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
