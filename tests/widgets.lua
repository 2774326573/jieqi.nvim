vim.env.XDG_STATE_HOME=vim.fn.tempname().."-state"
vim.fn.mkdir(vim.env.XDG_STATE_HOME,"p")
local w,cal,state=require("jieqi.weather"),require("jieqi.calendar"),require("jieqi.state")
assert(cal.lunar_label("2027-02-06")=="农历 · 正月初一")
assert(cal.lunar_label("2025-07-25")=="农历 · 闰六月初一")
assert(cal.month("2027-02-06")[3]:find("[ 6]",1,true))
assert(cal.week("2027-01-01")[2]==" 28  29  30  31 [ 1]  2   3 ")
assert(cal.week("2026-12-31")[2]==" 28  29  30 [31]  1   2   3 ")
assert(not w.parse({current={temperature_2m=vim.NIL}}))
local requests=0
vim.system=function(argv,opts,callback)
  requests=requests+1
  assert(argv[1]=="curl" and argv[2]=="-q")
  local url=argv[#argv]
  local obj
  if url:find("geocoding-api.open-meteo.com",1,true) then
    assert(url:find("%E6%B5%8B",1,true))
    obj={results={{name="测试城市",latitude=22.9,longitude=113.7}}}
  else
    assert(url:find("latitude=22.900&longitude=113.700",1,true))
    obj={current={temperature_2m=21.1,weather_code=3,relative_humidity_2m=81,apparent_temperature=22,time="2026-12-10T15:30"},
      daily={temperature_2m_min={15},temperature_2m_max={24}}}
  end
  callback({code=0,stdout=vim.json.encode(obj)})
end
vim.ui.select=function(items,_,callback) callback(items[1]) end
assert(w.lines()[1]:find("未设置",1,true))
w.refresh()
assert(requests==0)
w.choose("测试", function() end)
assert(vim.wait(1000,function() return w.lines()[1]:find("21°C",1,true)~=nil end))
assert(requests==2 and w.lines()[2]:find("81%",1,true))
assert(state.read("weather").name=="测试城市")
assert(w.toggle())
assert(w.lines()[1]:find("已关闭",1,true))
w.refresh()
assert(requests==2)
vim.env.NVIM_OFFLINE="1"
assert(w.toggle())
w.refresh()
assert(requests==2 and w.lines()[1]:find("离线",1,true))
print("Gregorian/lunar calendars, opt-in city selection, weather drawing, toggle and offline passed")
