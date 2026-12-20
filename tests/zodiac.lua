vim.env.XDG_STATE_HOME=vim.fn.tempname().."-zodiac"
vim.env.NVIM_OFFLINE="1"
vim.env.NVIM_JIEQI_MOTION="1"
local api=vim.api
local cal=require("jieqi.calendar")
local cycle=require("jieqi.festival_cycle")
assert(cal.date_label("2025-01-01")=="2025-01-01 · 甲辰龙年")
assert(cal.date_label("2026-12-31")=="2026-12-31 · 丙午马年")
assert(cal.date_label("2027-01-01")=="2027-01-01 · 丙午马年")
assert(cal.date_label("2027-02-05")=="2027-02-05 · 丙午马年")
assert(cal.date_label("2027-02-06")=="2027-02-06 · 丁未羊年")
assert(cal.date_label("2037-01-01")=="2037-01-01")
assert(not cycle.view("2026-12-29","23:59"))
assert(not cycle.view("2027-01-01","00:00"))
assert(cycle.view("2027-02-06","00:01").id=="spring_festival")
local dash={buf=api.nvim_get_current_buf(),win=api.nvim_get_current_win(),lines={},opts={}}
local ns=api.nvim_create_namespace("zodiac-test")
local marks=api.nvim_create_namespace("jieqi-canvas")
local function snapshot(buf)
  local out={}
  for _,m in ipairs(api.nvim_buf_get_extmarks(buf,marks,0,-1,{details=true})) do
    for _,chunk in ipairs(m[4].virt_text) do out[#out+1]=chunk[1]..chunk[2] end
  end
  assert(#out>0)
  return table.concat(out)
end
local canvas=require("jieqi.canvas")
local function render(view,t)
  canvas.draw(dash,"winter",ns,nil,t,nil,view,17)
  return snapshot(dash.buf)
end
local seen={}
for year=2025,2036 do
  local a=cycle.view(year.."-12-30","00:00")
  local b=cycle.view(year.."-12-31","23:59")
  assert(a.year==year and a.id==b.id and b.year==year)
  local still=render(a,nil)
  assert(not seen[still],"repeated pair "..year)
  seen[still]=true
  local start=render(a,1.4)
  assert(start~=render(a,2.2) and start==render(b,1.4))
  assert(still==render(b,nil))
end
local day="2026-12-30"
require("jieqi").setup({welcome=false,reminders=false,editor_themes=false,date_provider=function() return day end})
local notice
local old_notify=vim.notify
vim.notify=function(message) notice=message end
vim.cmd("JieqiDate 2027-01-01")
vim.notify=old_notify
assert(notice:find("丙午马年"),notice)
vim.cmd.JieqiInfo()
local info=false
for _,win in ipairs(api.nvim_list_wins()) do
  local lines=api.nvim_buf_get_lines(api.nvim_win_get_buf(win),0,-1,false)
  if table.concat(lines,"\n"):find("丙午马年") then info=true end
end
assert(info,"year missing from info window")
local welcome=require("jieqi.welcome")
local snacks={config={dashboard={}},dashboard={update=function() end}}
welcome.attach(snacks)
local function header()
  local block=snacks.config.dashboard.sections[1](dash)
  return block.header or block[2].header
end
local title=header()
assert(title:find("丙午马年") and title:find("迎丁未羊年") and title:find("距元旦还有 2 天"),title)
day="2027-01-01"
assert(header():find("丙午马年") and header():find("钟楼跨年"))
vim.cmd("JieqiZodiac 2026")
local function preview_title() return api.nvim_win_get_config(0).title[1][1] end
assert(preview_title():find("马") and preview_title():find("羊"))
local first=snapshot(0)
assert(vim.wait(900,function() return snapshot(0)~=first end,20))
api.nvim_feedkeys("l","mx",false)
assert(preview_title():find("羊") and preview_title():find("猴"))
api.nvim_feedkeys("q","mx",false)
assert(api.nvim_get_current_win()==dash.win and header():find("钟楼跨年"))
print("PASS: lunar New Year rollover, all twelve animated pairs, date gates and preview")
