-- A path ends at a place in the scene, not at the edge of a sprite.
-- Key poses specify foot position and apparent height at two depth planes.
local M={}
local figure=require("jieqi.scene_figure")
local gait=require("jieqi.scene_gait")
local arrival=require("jieqi.arrival")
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
local noise=require("jieqi.wind").noise
local function distance(a,b)
  return math.sqrt(((a[1]-b[1])/.59)^2+(a[2]-b[2])^2)
end

-- Ease into a normal walking pace, leaving most of each stride at full speed.
local function pace(u)
  local ramp=.13
  if u<=0 then return 0 end
  if u>=1 then return 1 end
  if u<ramp then return u*u/(2*ramp*(1-ramp)) end
  if u>1-ramp then return 1-(1-u)^2/(2*ramp*(1-ramp)) end
  return (u-ramp/2)/(1-ramp)
end

local function segment(a,b,u,dir)
  local k=pace(u)
  local function at(i) return a[i]+(b[i]-a[i])*k end
  local feet=gait.sample(a,b,k)
  feet.rest=u>=1 or u<=0
  return at(1),at(2),at(3),dir,feet
end

-- Travel only on the authored walkable strip. Random access by leg number
-- keeps redraws deterministic and costs the same after hours of running.
function M.walk(t,seed,a,b,offset,station)
  local key=(seed or 0)+(offset or 0)*997+b[1]*229+b[2]*53
  local dir=b[1]<.5 and 1 or -1
  local edge=dir==1 and -.58*b[3] or 1+.58*b[3]
  local start={edge,b[2]-.016,b[3]*.96}
  local delay=.05+.65*noise(key+1)
  local entrance=distance(start,b)/(.21+b[3]*.54)*(.85+.34*noise(key+2))
  local age=t-delay
  if age<entrance then return segment(start,b,age/entrance,dir) end
  if station then return b[1],b[2],b[3],dir,nil,age-entrance end
  local stride=math.max(.14,(a[3]+b[3])*.5)
  local period=(1.04+distance(a,b)/stride*1.06)*(.9+.31*noise(key+3))
  age=age-entrance
  -- Jitter the arrival times, keeping them ordered. Only adjacent targets
  -- are needed, even when a redraw happens after a long pause.
  local function arrival_at(n)
    return n==0 and 0 or period*(n+.36*noise(key+n*43)-.18)
  end
  local leg=math.floor(age/period)
  if age<arrival_at(leg) then leg=leg-1
  elseif age>=arrival_at(leg+1) then leg=leg+1 end
  local function target(n)
    if n==0 then return b end
    -- Some walks are broken by a pause midway, then continue in the
    -- same direction. Others end in a turn near either end of the lane.
    -- Alternate between two interleaved sets of stopping points. This
    -- keeps neighbouring stops apart without forcing an A-B-A route.
    local far=n==1 or noise(key+n*31)>.49
    local p=(n%2==0 and (far and .58 or 0) or (far and .87 or .29))
      +.13*noise(key+17*n)
    return {b[1]+(a[1]-b[1])*p,b[2]+(a[2]-b[2])*p,b[3]+(a[3]-b[3])*p}
  end
  local from,to=target(leg),target(leg+1)
  local start_at,finish=arrival_at(leg),arrival_at(leg+1)
  local span=finish-start_at
  local travel=distance(from,to)/stride
  local duration=math.min(span*.88,(.54+travel*1.24)*(.84+.38*noise(key+leg*73+8)))
  local rest=span-duration
  local elapsed=age-start_at
  local u=(elapsed-rest)/duration
  local facing=to[1]<from[1] and -1 or 1
  local prev=leg==0 and dir or (from[1]<target(leg-1)[1] and -1 or 1)
  -- Rotate carried items through the centre before the next step.
  local turn=pace(1+(elapsed-rest)/math.min(.46,rest))
  local hand=prev+(facing-prev)*turn
  local x,y,h,look,feet=segment(from,to,u,hand<0 and -1 or 1)
  feet.hand=hand
  if u<0 and rest>.65 and noise(key+leg*113)<.42 then
    feet.wave=math.sin(math.pi*elapsed/rest)
  end
  return x,y,h,look,feet
end

function M.station(d,x,y,h,coat,accent,face,t,pose)
  if not d.actor_time then return figure(d,x,y,h,coat,accent,face,t,pose) end
  local u,v,size,dir,feet,working=M.walk(d.actor_time,d.seed,nil,{x,y,h},.18,true)
  figure(d,u,v,size,coat,accent,face,working or d.actor_time,
    working and pose or "walk",dir,feet)
end

function M.actor(d,t,a,b,coat,accent,face,seconds,offset,action)
  if d.actor_time then
    local x,y,h,dir,feet=M.walk(d.actor_time,d.seed,a,b,offset)
    local pose=action or (feet.wave and "wave" or "walk")
    figure(d,x,y,h,coat,accent,face,d.actor_time+(offset or 0)*13,pose,dir,feet)
    return x,y,h,dir,feet.hand
  end
  if d.drop_time then
    local x,y,h,dir=b[1],b[2],b[3],b[1]<a[1] and -1 or 1
    figure(d,x,y,h,coat,accent,face,nil,action or "stand",dir)
    -- The umbrella and any carried objects follow the same vertical path.
    return x,arrival.feet(d.drop_time,y),h,dir
  end
  local x,y,h,dir,moving,k=M.track(t,a,b,seconds/M.walk_speed,offset)
  figure(d,x,y,h,coat,accent,face,t,action or (moving==1 and "walk" or "stand"),dir,t and gait.sample(a,b,k) or nil)
  return x,y,h,dir
end
return M
