-- Local responses only. Advance the wall clock and retry timer independently.
vim.env.XDG_STATE_HOME=vim.fn.tempname().."-weather-retry"
vim.env.NVIM_OFFLINE=nil
local state=require("jieqi.state")
assert(state.write("weather",{name="测试",latitude=20,longitude=110,enabled=true}))
local now=1800000000
os.time=function() return now end
local pending,calls,reply,draws=nil,0,nil,0
vim.defer_fn=function(fn,ms)
  assert(ms==1500 and not pending)
  pending=fn
end
vim.system=function(args,_,cb)
  assert(args[#args]:find("api.open-meteo.com/v1/forecast",1,true))
  calls=calls+1
  cb(reply)
end
local function wait_for(predicate)
  assert(vim.wait(500,predicate,5),"weather update not delivered")
end
local function draw() draws=draws+1 end
local function run_retry()
  local once=pending
  pending=nil
  once()
end
local function reset()
  package.loaded["jieqi.weather"]=nil
  calls,draws,pending=0,0,nil
  return require("jieqi.weather")
end
local w=reset()
reply={code=28,stdout="\n000"}
w.refresh(draw)
wait_for(function() return pending~=nil end)
assert(w.lines()[1]:find("超时") and w.lines()[1]:find("重试"))
w.refresh(draw,true)
assert(calls==1 and draws==0)
reply={code=0,stdout='{"current":{"temperature_2m":21,"weather_code":0}}\n200'}
run_retry()
wait_for(function() return draws==1 end)
assert(calls==2 and w.lines()[1]:find("21°C") and not pending)
reply={code=22,stdout="\n503"}
w.refresh(draw,true)
wait_for(function() return pending~=nil end)
run_retry()
wait_for(function() return draws==2 end)
assert(calls==4 and w.lines()[2]:find("上次数据"))
for i,gap in ipairs({30,90,300}) do
  now=now+gap-1
  w.refresh(draw)
  assert(calls==4+i-1)
  now=now+1
  w.refresh(draw)
  wait_for(function() return draws==2+i end)
  assert(not pending and calls==4+i)
end
w=reset()
reply={code=22,stdout="\n429"}
w.refresh(draw)
wait_for(function() return draws==1 end)
assert(not pending and w.lines()[1]:find("429"))
now=now+299
w.refresh(draw)
assert(calls==1)
now=now+1
w.refresh(draw)
wait_for(function() return draws==2 end)
assert(calls==2)
w=reset()
reply={code=0,stdout="invalid json\n200"}
w.refresh(draw)
wait_for(function() return pending~=nil end)
assert(w.lines()[1]:find("格式异常"))
assert(w.toggle())
run_retry()
assert(calls==1 and w.lines()[1]:find("已关闭"))
assert(w.toggle())
wait_for(function() return pending~=nil end)
vim.env.NVIM_OFFLINE="1"
run_retry()
assert(calls==2 and w.lines()[1]:find("离线"))
print("PASS: transient retry, no parallel requests, backoff, rate limit, stale data, disabled/offline")
