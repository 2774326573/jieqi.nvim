local path=require("jieqi.scene_path")
local left,right={.21,.94,.31},{.81,.96,.26}
local far={.43,.74,.18}
assert(path.walk(0,12,far,left,.3)<0)
assert(path.walk(0,12,far,right,.3)>1)
local different,stops,turns,continues=0,0,0,0
local last,previous,paused
for i=0,2400 do
  local t=i/20
  local x,y,size,dir,step=path.walk(t,12,far,left,.3)
  local other=path.walk(t,38,far,left,.3)
  if math.abs(x-other)>.02 then different=different+1 end
  if last then assert(math.abs(x-last)<.024,"jumped at "..t) end
  if t>4 then
    assert(x>=left[1]-1e-8 and x<=far[1]+1e-8 and y>=far[2] and y<=left[2])
    if step.rest and not paused then
      stops=stops+1
    elseif not step.rest and paused then
      if previous==dir then continues=continues+1 else turns=turns+1 end
    end
    if not step.rest then previous=dir end
    paused=step.rest
  end
  for _,foot in ipairs(step.feet) do
    if step.rest then assert(math.abs(foot.lift)<1e-8) end
  end
  last=x
end
assert(different>1000 and turns>3 and stops>10 and continues>2)
local x,y,_,_,feet,working=path.walk(90000,21,nil,right,.1,true)
assert(x==right[1] and y==right[2] and not feet and working>89990)
print("Side entrances, pauses, turns, independent routes, stationary workers and ground contact passed.")
