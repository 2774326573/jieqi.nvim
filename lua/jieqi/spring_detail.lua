-- Spring close-ups: keep half-block color on the lantern body, use Braille
-- only for its fine fringe and sky sparks. Each character contains 2x4 dots.
local M={}
local cycle=require("jieqi.festival_cycle")
local floor,sin,cos=math.floor,math.sin,math.cos
local lamps={{.135,.337,.094},{.865,.301,.088}}
local bursts={{.17,.161,.12},{.83,.115,.135},{.468,.055,.067}}
local bits={{1,2,4,64},{8,16,32,128}}
M.lamps=lamps
function M.lamp_x(x,y,t)
  return x+(t and sin(t*.7+y)*.005 or 0)
end

function M.frame(view,light,time,w,h,lane)
  local cells={}
  local zoom=cycle.zoom(view)
  local function dot(u,v,ink,sky)
    if sky and lane(.5+(u-.5)*zoom,.54+(v-.54)*zoom)~=1 then return end
    local sx,sy=.5+(u-.5)*zoom,.54+(v-.54)*zoom
    local x,y=floor(sx*w*2),floor(sy*h*4)
    if x<0 or y<0 or x>=w*2 or y>=h*4 then return end
    local i=floor(y/4)*w+floor(x/2)
    local c=cells[i] or {mask=0,ink=ink}
    local bit=bits[x%2+1][y%4+1]
    if floor(c.mask/bit)%2==0 then c.mask=c.mask+bit end
    c.ink=math.max(c.ink,ink)
    cells[i]=c
  end
  local t=time or .3
  if view.cue=="midnight" and not view.ambient then
    for j,f in ipairs(bursts) do
      local phase=(j*.31+t*.29)%1
      local radius=f[3]*(.30+.70*phase)
      for i=1,21 do
        local angle=i*2*math.pi/21+j*.23
        local reach=radius*(.75+.25*sin(i*8+j))
        local dx,dy=cos(angle)*reach,sin(angle)*reach*.92
        for k=0,13 do
          local a=.39+k*.045
          local fall=phase*.015*a*a
          if k<9 or (i+k)%3~=0 then
            dot(f[1]+dx*a,f[2]+dy*a+fall,
                k>=11 and 3 or (j==2 and 1 or 2),true)
          end
        end
        if (i+j)%3==0 then dot(f[1]+dx*1.11,f[2]+dy*1.11+phase*.021,2,true) end
      end
    end
  end
  if view.near>.53 then
    local ink=light.daylight>.5 and 4 or 5
    for _,lamp in ipairs(lamps) do
      local x,y,s=lamp[1],lamp[2],lamp[3]
      x=M.lamp_x(x,y,time)
      local swing=time and sin(time*1.2+y)*s*.045 or 0
      for i=-2,2 do
        for k=0,11 do
          local f=k/11
          dot(x+i*s*(.071+f*.019)+swing*f,y+s*(.555+f*(.33-.055*math.abs(i))),ink)
        end
      end
    end
  end
  return cells
end

function M.colors()
  return {"#F48C9D","#FFB56D","#FFF1BD","#A54E27","#FEC176"}
end
return M
