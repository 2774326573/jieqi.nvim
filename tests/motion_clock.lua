-- nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/motion_clock.lua
vim.env.XDG_STATE_HOME=vim.fn.tempname().."-motion"
vim.env.NVIM_OFFLINE="1"
vim.env.NVIM_JIEQI_MOTION="1"
local api=vim.api
local welcome=require("jieqi.welcome")
local samples={}
local start
package.loaded["jieqi.canvas"]={draw=function(_,season,_,_,t,_,_,offset)
  assert(season=="winter")
  if t then
    assert(type(offset)=="number")
    start=start or offset
    assert(offset==start,"snow jumped on redraw")
  end
  samples[#samples+1]=t or -1
end}
require("jieqi").setup({date_provider=function() return "2026-12-17" end,editor_themes=false,welcome=false,reminders=false})
local snacks={config={dashboard={}},dashboard={}}
local dash={win=api.nvim_get_current_win(),buf=api.nvim_get_current_buf(),lines={}}
local function redraw()
  snacks.config.dashboard.sections[1](dash)
  api.nvim_exec_autocmds("User",{pattern="SnacksDashboardUpdatePost"})
end
snacks.dashboard.update=redraw
welcome.attach(snacks)
redraw()
assert(vim.wait(1300,function() return samples[#samples] and samples[#samples]>.35 end,10))
local last=samples[#samples]
for _=1,4 do
  redraw()
  assert(samples[#samples]>=last,"dashboard refresh reset animation phase")
  last=samples[#samples]
end
api.nvim_exec_autocmds("FocusLost",{})
local function advances(reason)
  local before=#samples
  assert(vim.wait(750,function() return #samples>=before+3 end,10),reason)
  assert(samples[#samples]>samples[before],reason)
end
advances("snow froze on terminal focus loss")
redraw()
advances("redraw stopped unfocused snow")
api.nvim_exec_autocmds("FocusGained",{})
advances("focus reset animation phase")
local popup=api.nvim_open_win(api.nvim_create_buf(false,true),true,{
  relative="editor",row=1,col=1,width=10,height=5,style="minimal",
})
advances("floating window paused visible snow")
api.nvim_win_close(popup,true)
vim.cmd.tabnew()
vim.wait(100,function() return false end)
local count=#samples
vim.wait(320,function() return false end)
assert(#samples==count,"hidden dashboard still drawing")
vim.cmd.tabclose()
advances("snow did not resume")
vim.cmd.JieqiSettings()
local settings=api.nvim_get_current_win()
local function key(k) api.nvim_feedkeys(k,"mx",false) end
key("a")
assert(samples[#samples]==-1,"settings left the last animated frame on the dashboard")
key("a")
assert(samples[#samples]>=0 and api.nvim_get_current_win()==settings,"settings failed to resume in place")
advances("motion did not restart behind settings")
key("q")
vim.cmd.JieqiMotion()
assert(samples[#samples]==-1,"disabled motion must clear particles")
count=#samples
vim.wait(330,function() return false end)
assert(#samples==count,"disabled motion still drawing")
print("PASS: snow across redraws, focus loss and floats, hidden tab pause and motion toggle")
