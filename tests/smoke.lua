vim.env.XDG_STATE_HOME=vim.fn.tempname().."-state"
vim.fn.mkdir(vim.env.XDG_STATE_HOME,"p")
local count=0
local function check(ok,label)
  assert(ok,label)
  count=count+1
end
local function eq(a,b,label) check(a==b,(label or "")..": "..tostring(a).." ~= "..tostring(b)) end
local date,plugin,tasks,popup=require("jieqi.dates"),require("jieqi"),require("jieqi.tasks"),require("jieqi.popup")
local source=require("jieqi.data")
local lunar={spring_festival="01-01",lantern_festival="01-15",dragon_boat="05-05",qixi="07-07",mid_autumn="08-15",double_ninth="09-09"}
for year=2025,2036 do
  for key,md in pairs(source[year].festivals) do
    local iso=year.."-"..md
    eq(date.festival(iso),key,iso)
    if lunar[key] then
      local m,leap=date.lunar(iso)
      eq(m,lunar[key],iso); eq(leap,false,iso)
    end
  end
end
eq(date.festival("2027-02-06"),"spring_festival")
eq(date.festival("2027-02-07"),nil)
eq(date.festival("2030-02-03"),"spring_festival")
eq(date.festival("2037-02-15"),nil)
eq(date.parse("2026-02-29"),nil)
eq(date.parse("2026-99-99"),nil)
eq(date.next_day("2028-02-28"),"2028-02-29")
eq(date.next_day("2028-12-31"),"2029-01-01")
eq(date.today("china",1797955199),"2026-12-22")
eq(date.today("china",1797955200),"2026-12-23")
local month,leap=date.lunar("2025-07-25")
eq(month,"06-01");eq(leap,true)
local personal={{name="纪念日甲",lunar="06-01",art={"◎"},theme="paper"},
                {name="纪念日乙",date="12-22",art={"✿"}},
                {name="纪念日丙",lunar="06-01",include_leap=true}}
eq(#date.events("2025-07-25",personal),1)
eq(#date.events("2025-06-25",personal),2)
eq(plugin.plan("2025-06-25",{events=personal}),"jieqi-paper")
local fake="2026-12-21"
plugin.setup({date_provider=function() return fake end,events=personal,reminder_ms=500})
eq(vim.g.colors_name,"jieqi-night")
fake="2026-12-22";plugin.refresh()
eq(vim.g.colors_name,"jieqi-winter-solstice")
vim.cmd("JieqiTheme qixi")
eq(vim.g.colors_name,"jieqi-qixi")
fake="2027-02-06";plugin.refresh()
eq(vim.g.colors_name,"jieqi-qixi")
vim.cmd("JieqiTheme auto")
eq(vim.g.colors_name,"jieqi-spring-festival")
vim.cmd("colorscheme default")
fake="2027-02-20";plugin.refresh()
eq(vim.g.colors_name,"default")
vim.cmd("JieqiTheme auto")
eq(vim.g.colors_name,"jieqi-lantern-festival")
fake="2026-12-22";plugin.refresh()
local state_file=vim.fn.stdpath("state").."/jieqi/tasks.json"
check(tasks.add("校对清单","todo"),"add persisted")
check(tasks.add("构建项目","task"),"add task")
check(tasks.pin(1,tasks.list()[1]),"pin persisted")
eq(#tasks.summary().pinned,1)
eq(tasks.summary().count,2)
eq(tasks.toggle(1,{text="错误的选择",kind="todo",done=false}),nil)
local bad=vim.fn.tempname()
vim.fn.writefile({"[corrupt"},bad)
eq(tasks.add("不应覆盖","todo",bad),nil)
eq(vim.fn.readfile(bad)[1],"[corrupt")
vim.uv.fs_unlink(bad)
vim.cmd("JieqiWelcome")
local function contents() return table.concat(vim.api.nvim_buf_get_lines(0,0,-1,false),"\n") end
check(contents():find("节序 · 欢迎",1,true),"welcome buffer")
check(contents():find("冬至数九",1,true),"festival art")
check(contents():find("纪念日乙",1,true) and contents():find("✿",1,true),"personal art")
local function key(k)
  local name=vim.api.nvim_replace_termcodes(k,true,false,true)
  vim.api.nvim_feedkeys(name,"x",false)
end
key("l")
local listwin=vim.api.nvim_get_current_win()
eq(vim.api.nvim_win_get_config(listwin).relative,"editor")
eq(#vim.api.nvim_list_tabpages(),1)
check(contents():find("重要事项",1,true),"important section")
vim.cmd("JieqiList")
eq(vim.api.nvim_get_current_win(),listwin)
local function go(text)
  for i,l in ipairs(vim.api.nvim_buf_get_lines(0,0,-1,false)) do
    if l:find(text,1,true) then vim.api.nvim_win_set_cursor(0,{i,0}); return end
  end
  error("missing "..text)
end
go("校对清单");key("<CR>")
eq(tasks.summary().count,1)
eq(#tasks.summary().pinned,0)
go("构建项目");key("!")
eq(tasks.summary().pinned[1],"构建项目")
vim.ui.input=function(_,cb) cb("新建待办") end
key("a")
check(contents():find("新建待办",1,true),"mapping wrote and refreshed")
eq(tasks.summary().count,2)
key("q")
check(not vim.api.nvim_win_is_valid(listwin),"list float should close")
local before=vim.api.nvim_get_current_win()
vim.cmd("JieqiInfo")
local floats={}
for _,win in ipairs(vim.api.nvim_list_wins()) do
  local cfg=vim.api.nvim_win_get_config(win)
  if cfg.relative~="" then floats[#floats+1]=win;eq(cfg.focusable,false) end
end
eq(#floats,1);eq(vim.api.nvim_get_current_win(),before)
local floating=table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(floats[1]),0,-1,false),"\n")
check(floating:find("构建项目",1,true)~=nil,"important title")
check(floating:find("新建待办",1,true)~=nil,"expanded regular todo title")
check(vim.wait(1000,function() return not vim.api.nvim_win_is_valid(floats[1]) end),"float expires")
check(vim.uv.fs_stat(state_file)~=nil,"tasks on disk")

-- Timer levels (>20m blue, 10-20m yellow, 5-10m red, <=5m orange-red) & due check
local base_now = 1800000000
eq(tasks.timer_info({ done = false, due_at = base_now + 35 * 60 }, base_now).hl, "JieqiTimerBlue")
eq(tasks.timer_info({ done = false, due_at = base_now + 25 * 60 }, base_now).hl, "JieqiTimerBlue")
eq(tasks.timer_info({ done = false, due_at = base_now + 15 * 60 }, base_now).hl, "JieqiTimerYellow")
eq(tasks.timer_info({ done = false, due_at = base_now + 8 * 60 }, base_now).hl, "JieqiTimerRed")
eq(tasks.timer_info({ done = false, due_at = base_now + 3 * 60 }, base_now).hl, "JieqiTimerOrangeRed")
eq(tasks.timer_info({ done = false, due_at = base_now - 120 }, base_now).hl, "JieqiTimerOrangeRed")
local parsed_due, parse_err = tasks.parse_due("25", base_now)
eq(parse_err, nil)
eq(parsed_due, base_now + 25 * 60)
assert(tasks.add("定时任务", "task", nil, base_now - 60))
local due_items = assert(tasks.check_due(base_now))
eq(#due_items, 1)
eq(due_items[1].text, "定时任务")
eq(#assert(tasks.check_due(base_now)), 0)
local alarm = require("jieqi.alarm")
local m1 = alarm.mode()
local m2 = assert(alarm.cycle())
check(m1 ~= m2, "alarm mode cycles")
local iv1 = alarm.interval()
local iv2 = assert(alarm.cycle_interval())
check(iv1 ~= iv2, "alarm interval cycles")
assert(alarm.set_interval("5m"))
alarm.reset_tracker()

-- Periodic reminders & <=20m sticky popup + interactive check-off
vim.cmd("enew!")
local edit_win = vim.api.nvim_get_current_win()
local live_now = os.time()
assert(tasks.add("临近交付", "task", nil, live_now + 15 * 60))
local sum_live = assert(tasks.summary(nil, live_now))
check(#tasks.urgent_items(sum_live, 20 * 60) >= 1, "urgent item detected under 20m")
local first_rem = alarm.collect_reminders(sum_live, live_now)
check(#first_rem >= 1, "stage entry triggers reminder")
local second_rem = alarm.collect_reminders(sum_live, live_now + 60)
eq(#second_rem, 0)
local periodic_rem = alarm.collect_reminders(sum_live, live_now + 5 * 60 + 5)
check(#periodic_rem >= 1, "5m periodic reminder triggers")

check(popup.sync_sticky(plugin.context(), { force_ui = true, now = live_now }), "sticky popup opens for <=20m")
local sw = popup.sticky_win()
check(sw ~= nil, "sticky win handle valid")
eq(vim.api.nvim_get_current_win(), edit_win)
vim.cmd("JieqiFocus")
eq(vim.api.nvim_get_current_win(), sw)
key("1")
-- Mark any remaining <=20m items if present, verify check-off persisted
local after_sum = assert(tasks.summary(nil, live_now))
local still_urgent = tasks.urgent_items(after_sum, 20 * 60)
check(#still_urgent < #tasks.urgent_items(sum_live, 20 * 60), "pressing 1 checks off task in float")
-- Check off remaining urgent item (e.g. overdue 定时任务 from earlier test) if any
while popup.sticky_win() ~= nil do
  vim.cmd("JieqiFocus")
  key("1")
end
eq(popup.sticky_win(), nil)
eq(vim.api.nvim_get_current_win(), edit_win)
print(("Jieqi: %d checks passed"):format(count))
