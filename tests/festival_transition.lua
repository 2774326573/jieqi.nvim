local trans=require("jieqi.festival_transition")
local now=0
local state={clock=function() return now end,duration=1}
local function step(id,stage,width)
  return trans.begin(state,{id=id,stage=stage},width or 80,24)
end
local first,fade=step("qingming","setup")
assert(not fade)
first[0],first[1]="#000000","#FFFFFF"
local second,start=step("qingming","festival")
local name,a,b=start(0,"#FFFFFF","#000000")
assert(name=="JieqiFade1" and a=="#000000" and b=="#FFFFFF")
now=.5
local frame,half=step("qingming","festival")
assert(frame==second)
local _,mid,other=half(0,"#FFFFFF","#000000")
assert(mid=="#808080" and other=="#808080")
frame[0],frame[1]=mid,other
local _,next_scene=step("dragon_boat","festival")
local _,u,v=next_scene(0,"#FA9010","#1172BB")
assert(u==mid and v==other,"interrupted fade jumped to an endpoint")
now=1.6
assert(not select(2,step("dragon_boat","festival")) and not state.from)
assert(not select(2,step("winter_solstice","festival",81)),"reused an incorrectly sized frame")
assert(trans.ease(.1)<.1 and trans.ease(.9)>.9)
print("PASS: stage dissolve, midpoint, interrupted switch, completion and resize")

-- A calendar phase lasts hours. Only the short playback clock may blend
-- the mountain sky with the solstice room.
local api=vim.api
local canvas=require("jieqi.canvas")
local cycle=require("jieqi.festival_cycle")
local light=require("jieqi.landscape").light("winter","18:01","07:00","17:43")
local dash={buf=api.nvim_get_current_buf(),win=api.nvim_get_current_win(),lines={}}
local ns=api.nvim_create_namespace("solstice-transition-test")
local marks=api.nvim_create_namespace("jieqi-canvas")
local playback={clock=function() return now end}
local function corner(date,clock,elapsed)
  now=elapsed
  local view=cycle.view(date,clock)
  canvas.draw(dash,"winter",ns,nil,7,light,view,12,nil,playback)
  local mark=api.nvim_buf_get_extmarks(dash.buf,marks,0,-1,{details=true,limit=1})[1]
  local name=mark[4].virt_text[1][2]
  return assert(api.nvim_get_hl(ns,{name=name,link=false}).bg)
end
local room=corner("2026-12-22","18:01",0)
playback={clock=function() return now end}
local mountain=corner("2026-12-19","18:01",1)
assert(room~=mountain)
playback={clock=function() return now end}
assert(corner("2026-12-20","18:01",0)==room,"fresh welcome mixed mountains into the solstice room")
assert(corner("2026-12-24","00:00",1)==room,"leaving the festival jumped")
assert(corner("2026-12-24","00:00",1.61)==mountain,"mountain scene never settled")
assert(corner("2026-12-20","00:00",2)==mountain,"entering the festival jumped")
local middle=corner("2026-12-20","00:00",2.3)
assert(middle~=room and middle~=mountain,"missing intermediate frame")
assert(corner("2026-12-20","00:00",2.61)==room,"calendar time stalled the transition")
for i,date in ipairs({"2026-12-20","2026-12-21","2026-12-23"}) do
  corner(date,"18:01",3+i)
  assert(corner(date,"18:01",3+i+.61)==room,"partial scene on "..date)
end
print("PASS: complete solstice scene on startup and timed transitions to and from the landscape")
