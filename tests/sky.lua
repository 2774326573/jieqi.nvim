-- Render every weather code offline. A redraw at the same instant must be stable.
vim.env.XDG_STATE_HOME=vim.fn.tempname().."-sky"
vim.env.NVIM_OFFLINE=nil
local state=require("jieqi.state")
assert(state.write("weather",{name="测试",latitude=21,longitude=115}))
local weather=require("jieqi.weather")
local sky=require("jieqi.sky")
local motion=require("jieqi.motion")
local landscape=require("jieqi.landscape")
local canvas=require("jieqi.canvas")
local light=landscape.light("winter","12:00")
local night=landscape.light("summer","22:00")
local codes={
  clear={0},cloud={1,2,3},fog={45,48},snow={71,73,75,77,85,86},
  rain={51,53,55,56,57,61,63,65,66,67,80,81,82},storm={95,96,97,99},
}
local api=vim.api
local ns=api.nvim_create_namespace("sky-test")
local dash={buf=api.nvim_get_current_buf(),win=api.nvim_get_current_win(),lines={}}
local function render(season,s,t,view)
  canvas.draw(dash,season,ns,nil,t,light,view,143.2,s)
  local out={}
  for _,mark in ipairs(api.nvim_buf_get_extmarks(dash.buf,api.nvim_get_namespaces()["jieqi-canvas"],0,-1,{details=true})) do
    for _,pair in ipairs(mark[4].virt_text) do out[#out+1]=pair[1]..pair[2] end
  end
  return table.concat(out)
end
local function profile(code,dir)
  return sky.profile(weather.parse({current={weather_code=code,temperature_2m=15,
    wind_speed_10m=18,wind_direction_10m=dir or 270,cloud_cover=60}}))
end
for kind,list in pairs(codes) do
  for _,c in ipairs(list) do
    local s=profile(c)
    assert(s.kind==kind and s.wind>.5 and profile(c,90).wind<-.5)
    local id=motion.scene_effect("winter",light,nil,s)
    assert((kind=="snow")== (id=="winter_snow"))
    local a=render("winter",s,7)
    assert(#a>0 and a==render("winter",s,7),"redraw jump: "..c)
    assert(a~=render("winter",s,21.8),"static: "..c)
  end
end
for _,season in ipairs({"spring","summer","autumn","winter"}) do
  local id=motion.scene_effect(season,light)
  assert(motion.continuous(id))
  for _,s in ipairs({false,profile(0),profile(2),profile(3),profile(45),profile(65),profile(75),profile(95)}) do
    local a=render(season,s,22)
    assert(a~=render(season,s,43),season.." froze")
  end
end
assert(motion.scene_effect("summer",night)=="summer_fireflies")
for _,id in ipairs({"spring_petals","summer_fireflies","autumn_leaves","birds","stars","winter_snow"}) do
  local samples={}
  for _,t in ipairs({3.1,13.1,63.1,123.1,723.1}) do
    local frame=motion.frame(id,t,128,80)
    assert(next(frame),id)
    assert(vim.deep_equal(frame,motion.frame(id,t,128,80)))
    for _,old in ipairs(samples) do assert(not vim.deep_equal(frame,old),id.." repeated") end
    samples[#samples+1]=frame
  end
end
assert(profile(65).amount>profile(51).amount and profile(75).amount>profile(71).amount)
for _,id in ipairs({"winter_solstice","christmas"}) do
  local v={id=id,near=1,stage="festival",international=id=="christmas",day=.6}
  -- Christmas lights and stove flames animate even when the sky is clear.
  local hits=0
  sky.outside({e=function() hits=hits+1 end,l=function() hits=hits+1 end},
    {sky=profile(0)},5,64,0,0,1,1)
  assert(hits==0,"snow on clear holiday")
  assert(render("winter",profile(0),5,v)~=render("winter",profile(0),25,v))
  for _,code in ipairs({3,45,65,75}) do
    assert(render("winter",profile(code),5,v)~=render("winter",profile(code),25,v),id.." static "..code)
  end
end
-- The solstice window must show the selected weather even before festival day.
local approach=require("jieqi.festival_cycle").view("2026-12-20","18:01")
assert(approach.id=="winter_solstice" and approach.stage=="approach")
local clear=render("winter",profile(0),7,approach)
local snow=render("winter",nil,7,approach)
assert(clear~=snow,"switching from clear weather to seasonal snow left the scene unchanged")
assert(snow~=render("winter",nil,13,approach),"seasonal snow froze before the solstice")
assert(weather.sky().kind=="waiting" and not weather.sky("season"))
vim.system=function(args,_,cb)
  assert(args[#args]:find("wind_speed_10m,wind_direction_10m,cloud_cover",1,true))
  cb({code=0,stdout=vim.json.encode({current={weather_code=3,temperature_2m=16}})})
end
weather.refresh()
assert(vim.wait(500,function() return weather.sky().kind=="cloud" end))
assert(not weather.sky("season") and weather.lines()[1]:find("阴"))
vim.env.NVIM_OFFLINE="1"
assert(not weather.sky())
print("PASS: four seasons, WMO codes, directional wind, continuous movement, holiday weather and fallback")
