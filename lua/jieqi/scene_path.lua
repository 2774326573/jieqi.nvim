-- A path ends at a place in the scene, not at the edge of a sprite.
-- Key poses specify foot position and apparent height at two depth planes.
local M={}
local figure=require("jieqi.scene_figure")
local gait=require("jieqi.scene_gait")
M.walk_speed=1.38
function M.track(t,a,b,seconds,offset)
  if t==nil then return a[1],a[2],a[3],1,0,0 end
  local p=(t/seconds+(offset or 0))%2
  local direction=p<1 and 1 or -1
  local u=p<1 and p or 2-p
  -- Briefly settle at either end; most of the path is travelled at a steady pace.
  local k=math.max(0,math.min(1,(u-.045)/.91))
  if b[1]<a[1] then direction=-direction end
  return a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k,
    direction,(k>0 and k<1) and 1 or 0,k
end
function M.actor(d,t,a,b,coat,accent,face,seconds,offset,action)
  local x,y,h,dir,moving,k=M.track(t,a,b,seconds/M.walk_speed,offset)
  figure(d,x,y,h,coat,accent,face,t,action or (moving==1 and "walk" or "stand"),dir,t and gait.sample(a,b,k) or nil)
  return x,y,h,dir
end
return M
