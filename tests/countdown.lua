vim.env.XDG_STATE_HOME=vim.fn.tempname().."-countdown"
vim.env.NVIM_OFFLINE="1"
local api=vim.api
local day="2026-12-20"
local jieqi=require("jieqi")
jieqi.setup({welcome=false,editor_themes=false,reminders=false,date_provider=function() return day end})
local welcome=require("jieqi.welcome")
local dash={win=api.nvim_get_current_win(),buf=api.nvim_get_current_buf(),opts={},lines={}}
local function header(date,wide)
  day=date
  dash.opts.width=wide and 20 or 120
  local blocks=welcome.sections()[1](dash)
  return wide and blocks[2].header or blocks.header
end
local function contains(text,expected)
  assert(text:find(expected,1,true),"missing "..expected.." in "..text)
end
local solstice="距冬至还有 2 天 · 12月22日"
local popup=require("jieqi.popup")
local function reminder(date)
  day=date
  return table.concat(popup.lines(jieqi.context()),"\n")
end
assert(reminder("2026-12-18")=="","too early for an automatic reminder")
contains(reminder("2026-12-19"),"距冬至还有 3 天")
contains(reminder("2026-12-22"),"今天是冬至")
contains(reminder("2026-12-25"),"今天是圣诞节")
contains(header("2026-12-20"),solstice)
contains(header("2026-12-20",true),solstice)
contains(header("2026-12-21"),"距冬至还有 1 天")
contains(header("2026-12-22"),"今天是冬至")
contains(header("2026-12-23"),"距圣诞节还有 2 天")
contains(header("2026-12-31"),"距元旦还有 1 天 · 1月1日")
contains(header("2028-02-28"),"距清明节还有 36 天")
contains(header("2033-02-13"),"距元宵节、情人节还有 1 天")
contains(header("2033-02-14"),"今天是元宵节、情人节")
vim.g.jieqi_international=0
assert(reminder("2026-12-24")=="","disabled international holiday leaked into reminder")
contains(header("2033-02-13"),"距元宵节还有 1 天")
contains(header("2026-12-31"),"距春节还有 37 天 · 2月6日")
assert(not header("2036-12-31"):find("还有",1,true))
vim.g.jieqi_international=1
day="2026-12-20"
local function contents() return table.concat(api.nvim_buf_get_lines(0,0,-1,false),"\n") end
vim.cmd.JieqiWelcome()
contains(contents(),solstice)
day="2026-12-21"
jieqi.refresh()
contains(contents(),"距冬至还有 1 天")
welcome.attach({config={dashboard={}},dashboard={update=function() end}})
vim.cmd.JieqiCalendar()
contains(contents(),"距冬至还有 1 天")
print("PASS: countdown on both dashboards and calendar, date rollover, leap day, overlap and opt-out")
