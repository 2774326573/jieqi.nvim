vim.env.XDG_STATE_HOME=vim.fn.tempname().."-state"
vim.fn.mkdir(vim.env.XDG_STATE_HOME,"p")
local w,state=require("jieqi.weather"),require("jieqi.state")
local real_time=os.time
local now=1796893200 -- 2026-12-10 09:00 UTC
os.time=function(arg) return arg and real_time(arg) or now end
local function epoch(day,hh,mm)
  return 1796860800+(day-10)*86400+hh*3600+mm*60
end
local function payload(day)
  return {utc_offset_seconds=9*3600,
    current={temperature_2m=14,weather_code=0,time=day.."T18:00"},
    daily={time={day},sunrise={day.."T06:45"},sunset={day.."T16:29"},
      temperature_2m_min={5},temperature_2m_max={15}}}
end
local count=0
local day="2026-12-10"
vim.system=function(argv,_,callback)
  count=count+1
  local url=argv[#argv]
  local data
  if url:find("geocoding%-api") then
    data={results={{name="测试乙",latitude=36,longitude=140}}}
  else
    assert(url:find("sunrise,sunset",1,true) and url:find("timezone=auto",1,true))
    data=payload(day)
  end
  callback({code=0,stdout=vim.json.encode(data)})
end
vim.ui.select=function(items,_,callback) callback(items[1]) end
assert(w.clock():find("本机时间 %d%d:%d%d:%d%d") and not w.sun() and count==0)
assert(state.write("weather",{name="测试甲",latitude=35,longitude=139}))
package.loaded["jieqi.weather"]=nil
w=require("jieqi.weather")
w.refresh()
assert(vim.wait(500,function() return w.sun()~=nil end))
local rise,set,clock=w.sun()
assert(rise=="06:45" and set=="16:29" and clock=="18:00")
assert(w.clock()=="城市时间 18:00:00" and w.phase()=="night")
assert(w.lines()[3]=="日出 06:45  ·  日落 16:29")
assert(w.phase(epoch(10,3,0))=="day")
assert(w.phase(epoch(9,21,45))=="dawn")
assert(w.phase(epoch(10,7,29))=="dusk")
assert(w.clock(epoch(10,9,1))=="城市时间 18:01:00")
now=epoch(10,14,59); w.refresh(nil,true)
assert(vim.wait(500,function() return w.clock()=="城市时间 23:59:00" and count==2 end))
vim.wait(50,function() return false end)
now=epoch(10,15,0);day="2026-12-11"
assert(not w.sun(),"do not show previous day's solar times")
w.refresh()
assert(vim.wait(500,function() return count==3 and w.sun()=="06:45" end))
local bad=payload(day)
bad.daily.sunrise={"2026-12-10T06:45"}; bad.daily.sunset={vim.NIL}
local parsed=w.parse(bad)
assert(not parsed.rise and not parsed.set)
assert(w.toggle())
w.choose("测试乙")
assert(vim.wait(500,function() return w.location()=="测试乙" end))
local _,enabled=w.location()
assert(not enabled and not w.sun() and count==4)
vim.env.NVIM_OFFLINE="1"
w.refresh(nil,true)
assert(count==4 and w.clock():find("本机时间 %d%d:%d%d:%d%d"))

-- HTTP Date header parsing & online time calibration
assert(w.parse_http_date("HTTP/2 200\r\nDate: Thu, 10 Dec 2026 09:00:05 GMT\r\n") == epoch(10,9,0) + 5)
vim.env.NVIM_OFFLINE=nil
now=epoch(10,9,0)
vim.system=function(_argv,_,callback)
  callback({code=0,stdout="HTTP/2 200\r\nDate: Thu, 10 Dec 2026 09:00:42 GMT\r\n"})
end
local synced_redrew=false
w.sync_time(function() synced_redrew=true end, true)
assert(vim.wait(500,function() return synced_redrew end))
local off,synced=w.time_offset()
assert(synced and off==42, "expected +42s offset, got "..tostring(off))
assert(w.clock():match(":42$") ~= nil, "calibrated clock should include +42s: "..tostring(w.clock()))
os.time=real_time
print("Solar times, city clock, seconds, online calibration, daylight phases, midnight rollover and disabled forecast passed")
