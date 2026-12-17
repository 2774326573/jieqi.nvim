-- The gait is measured in screen-projected body lengths along the route.
-- Each half-cycle advances one step. A foot in stance does not follow the hips.
local M={}
local floor, min, max, sqrt, sin = math.floor,math.min,math.max,math.sqrt,math.sin
local function mix(a,b,k) return a+(b-a)*k end
function M.sample(a,b,k)
  local avg=(a[3]+b[3])*.5
  local dx,dy=(b[1]-a[1])/.59,b[2]-a[2]
  local steps=max(2,floor(sqrt(dx*dx+dy*dy)/avg/.27+.5))
  -- One last half-step brings the trailing foot alongside the planted one.
  local intervals=steps
  steps=steps+1
  local p=max(0,min(1,k))*steps
  local step=min(steps-1,floor(p))
  local u=p-step
  local stance=step%2+1
  local feet={}
  for i=1,2 do
    local side=i==1 and -1 or 1
    local anchor=step/intervals
    local lift=0
    if i~=stance then
      local s=u*u*(3-2*u)
      anchor=mix(max(0,step-1),min(intervals,step+1),s)/intervals
      lift=.095*sin(u*math.pi)
    end
    local h=mix(a[3],b[3],anchor)
    feet[i]={x=mix(a[1],b[1],anchor)+side*h*.059,y=mix(a[2],b[2],anchor),
      h=h,lift=lift*h}
  end
  return {feet=feet,stance=stance,steps=steps,step=step,progress=u,
    swing=(stance==1 and -1 or 1)*sin(u*math.pi)}
end
return M
