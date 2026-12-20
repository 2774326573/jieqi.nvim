vim.env.XDG_STATE_HOME=vim.fn.tempname().."-spring"
vim.env.NVIM_OFFLINE="1"
local cycle=require("jieqi.festival_cycle")
local api=vim.api
local eve=cycle.view("2027-02-05","23:59")
local day=cycle.view("2027-02-06","00:00")
assert(eve.spring_year==2027 and day.spring_year==2027,"missing incoming lunar year")
assert(cycle.view("2027-02-05","00:00").spring_year==2027)
assert(cycle.view("2027-02-06","23:59").spring_year==2027)
assert(not cycle.view("2027-02-04","23:59").spring_year)
assert(not cycle.view("2027-02-07","00:00").spring_year)
assert(not cycle.view("2027-02-20","00:00").spring_year)

local zodiac=require("jieqi.zodiac")
local seen={}
for year=2025,2036 do
  local iso=year.."-"..require("jieqi.data")[year].festivals.spring_festival
  local scene=cycle.view(iso,"00:08")
  assert(scene.spring_year==year)
  local layer=zodiac.spring(scene,2,120,58,{})
  assert(next(layer) and not vim.deep_equal(layer,zodiac.spring(scene,3,120,58,{})))
  for _,other in ipairs(seen) do assert(not vim.deep_equal(layer,other)) end
  seen[#seen+1]=layer
end
for _,size in ipairs({{32,24},{80,46},{120,58},{200,90}}) do
  local w,h=unpack(size)
  local pair=zodiac.spring(eve,nil,w,h,{})
  local single=zodiac.spring(day,nil,w,h,{})
  assert(vim.deep_equal(pair,zodiac.spring(eve,nil,w,h,{})))
  assert(vim.tbl_count(pair)>vim.tbl_count(single) and next(single))
  for at,c in pairs(pair) do
    local x=at%w
    assert(at>=w*h*.35 and at<w*h and (x<w*.28 or x>w*.72))
    if x>w*.5 then assert(single[at]==c) else assert(not single[at]) end
  end
end

-- Compare resolved colours to the original street at the same instant.
local canvas=require("jieqi.canvas")
local ns=api.nvim_create_namespace("spring-test")
local dash={buf=api.nvim_get_current_buf(),win=api.nvim_get_current_win(),lines={}}
local now=0
local state={clock=function() return now end}
local function render(view,transition)
  local s=transition or {}
  canvas.draw(dash,"winter",ns,nil,3,require("jieqi.landscape").light("winter","00:00"),view,12,nil,s)
  return s.frame
end
for _,scene in ipairs({eve,day}) do
  local original=vim.deepcopy(scene)
  original.spring_year=nil
  local base=render(original)
  local full=render(scene)
  local plain=vim.deepcopy(scene)
  plain.cue=nil
  local quiet=render(plain)
  local fireworks,mascot=false,false
  for at,color in pairs(full) do
    if at<vim.o.columns*10 then
      assert(color==base[at],"zodiac painted over the sky")
      if color~=quiet[at] then fireworks=true end
    elseif color~=base[at] then mascot=true end
  end
  assert(fireworks and mascot,"expected simultaneous fireworks and animals")
end
render(eve,state)
render(day,state)
assert(state.from)
now=.65
assert(vim.deep_equal(render(day,state),render(day)) and not state.from,"stale Eve pixels")

local today="2026-12-30"
require("jieqi").setup({welcome=false,reminders=false,editor_themes=false,date_provider=function() return today end})
require("jieqi.welcome").attach({config={dashboard={}},dashboard={update=function() end}})
local function title() return api.nvim_win_get_config(0).title[1][1] end
vim.cmd("JieqiFestival 除夕")
assert(title():find("除夕") and title():find("马") and title():find("羊"))
api.nvim_feedkeys("l","mx",false)
assert(title():find("春节") and title():find("羊") and not title():find("马"))
api.nvim_feedkeys("q","mx",false)
today="2027-02-06"
vim.cmd("JieqiFestival 春节")
assert(title():find("丁未羊年"))
api.nvim_feedkeys("q","mx",false)
print("PASS: New Year's Eve pair, twelve lunar mascots, midnight fireworks, fade and preview")
