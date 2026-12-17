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
