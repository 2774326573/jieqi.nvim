vim.env.XDG_STATE_HOME=vim.fn.tempname().."-state"
vim.fn.mkdir(vim.env.XDG_STATE_HOME,"p")
local cycle,street,l=require("jieqi.festival_cycle"),require("jieqi.lantern_street"),require("jieqi.landscape")
assert(not cycle.view("2026-02-28","23:59"))
local a=assert(cycle.view("2026-03-01","20:00"))
local b=assert(cycle.view("2026-03-02","20:00"))
local live=assert(cycle.view("2026-03-03","20:00","lantern_festival"))
local away=assert(cycle.view("2026-03-04","08:00"))
assert(a.stage=="approach" and a.near<b.near and b.near<live.near and live.near==1)
assert(away.stage=="depart" and away.near<1 and away.near>0)
assert(cycle.view("2026-03-02","00:00").near-cycle.view("2026-03-01","23:59").near<.001)
assert(cycle.view("2026-03-03","00:00").near-cycle.view("2026-03-02","23:59").near<.001)
assert(cycle.view("2026-03-04","00:00").near==1 and not cycle.view("2026-03-05","00:00"))
assert(not cycle.view("2026-03-02","18:00","qingming"))
local day=l.light("spring","12:00","06:46","18:30")
local night=l.light("spring","20:45","06:46","18:30")
assert(street.lamp_strength(live,day)==0 and street.lamp_strength(live,night)>.7)
assert(street.lamp_strength(away,night)<street.lamp_strength(live,night))
assert(not vim.deep_equal(street.palette(live,day),street.palette(live,night)))
local seen={}
for _,view in ipairs({a,b,live,away}) do
  local paint=street.sample(view,night,.28)
  local pixels={}
  for y=0,73 do for x=0,143 do
    local c=paint(x/144,y/74)
    assert(c>=1 and c<=24)
    pixels[#pixels+1]=string.char(c)
  end end
  local k=table.concat(pixels);assert(not seen[k]);seen[k]=true
end
print("Lantern approach/full/retreat, midnight continuity, lamp lighting and scene bounds passed")

-- Hong Kong Observatory calendar: Feb 19 is first lunar month day 14,
-- Feb 20 is day 15. The weather city is still on its own Feb 19 at 08:00.
-- https://www.hko.gov.hk/en/gts/time/calendar/text/files/T2027e.txt
local dates=require("jieqi.dates")
local weather=require("jieqi.weather")
local state=require("jieqi.state")
local now=1803052740 -- 2027-02-19 15:59 UTC
local real_time=os.time
os.time=function(arg) return arg and real_time(arg) or now end
assert(os.date("!%Y-%m-%d %H:%M",now)=="2027-02-19 15:59")
vim.env.NVIM_OFFLINE="0"
assert(state.write("weather",{name="UTC−08:00 test",latitude=47,longitude=-122}))
vim.system=function(_,_,cb)
  cb({code=0,stdout=vim.json.encode({
    utc_offset_seconds=-28800,
    current={temperature_2m=10,weather_code=1},
    daily={time={"2027-02-19"},sunrise={"2027-02-19T07:15"},sunset={"2027-02-19T17:37"}},
  })})
end
weather.refresh()
assert(vim.wait(500,function() return weather.sun()~=nil end))
local function snapshot()
  local date=dates.today("china")
  local _,city=weather.clock()
  local view=assert(cycle.view(date,os.date("!%H:%M",now+28800),dates.festival(date)))
  local light=weather.light("winter")
  return {date=date,lunar=dates.lunar(date),city=city,view=view,light=light,
    lamp=street.lamp_strength(view,light)}
end
local before=snapshot()
now=now+60
local after=snapshot()
assert(before.lunar=="01-14" and after.lunar=="01-15")
assert(before.city=="07:59" and after.city=="08:00")
assert(before.view.stage=="setup" and after.view.stage=="festival")
assert(math.abs(after.view.near-before.view.near)<.001)
assert(math.abs(after.light.daylight-before.light.daylight)<.02)
assert(math.abs(after.lamp-before.lamp)<.02)
local function at(date,t)
  return street.lamp_strength(assert(cycle.view(date,t)),night)
end
assert(math.abs(at("2027-02-19","23:59")-at("2027-02-20","00:00"))<.001)
assert(math.abs(at("2027-02-20","23:59")-at("2027-02-21","00:00"))<.001)
local dusk0=l.light("winter","17:43","07:15","17:37")
local dusk1=l.light("winter","17:44","07:15","17:37")
local light0=street.lamp_strength(live,dusk0)
local light1=street.lamp_strength(live,dusk1)
assert(light1>light0 and light1-light0<.04)
os.time=real_time
print("China festival rollover, UTC−08:00 city lighting, continuous lamp intensity, and consecutive dusk minutes passed")
