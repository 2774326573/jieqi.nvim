-- Sparse colour overlays for the eight calendar festivals.
local M={}
local tau=math.pi*2
local effects={}
function M.frame(id,t,w,h)
  local pixels={}
  local effect=effects[id]
  if not effect then return pixels end
  local function pixel(x,y,color)
    x,y=math.floor(x+.5),math.floor(y+.5)
    if x>=0 and x<w and y>=0 and y<h then pixels[y*w+x]=color end
  end
  local function disk(x,y,rx,ry,color)
    for yy=math.ceil(y-ry),math.floor(y+ry) do
      for xx=math.ceil(x-rx),math.floor(x+rx) do
        if ((xx-x)/rx)^2+((yy-y)/ry)^2<=1 then pixel(xx,yy,color) end
      end
    end
  end
  effect(t,w,h,pixel,disk)
  return pixels
end
function M.supports(id) return effects[id]~=nil end

effects.spring_festival=function(t,w,h,px)
  -- Two fireworks bloom into the clear sky in the left and right margins.
  for i,x in ipairs({.14,.86}) do
    local phase=(t*.45+i*.37)%1
    if phase<.18 then
      px(x*w,(.41-phase)*h,9)
      px(x*w,(.45-phase)*h,8)
    else
      local r=(phase-.12)*math.min(w,h)*.24
      for a=1,18 do
        local angle=a*tau/18+i
        px(x*w+math.cos(angle)*r,.23*h+math.sin(angle)*r, (a%4==0 or phase>.68) and 8 or 9)
      end
    end
  end
end
effects.lantern_festival=function(t,w,h,px,disk)
  for i,x in ipairs({.06,.16,.85,.94}) do
    local y=(.72-(t*.13+i*.22)%1)*h
    local cx=x*w+math.sin(t+i)*1.5
    disk(cx,y,math.max(1,w*.017),math.max(2,h*.035),8)
    disk(cx,y,1,1.5,9)
    px(cx,y+math.max(3,h*.05),9)
  end
end
effects.qingming=function(t,w,h,px)
  for i=1,math.floor(w/3) do
    local y=(i*19+t*h*.42)%h
    local x=(i*43-y*.28)%w
    px(x,y,7); px(x-.5,y+1,5)
  end
end
effects.dragon_boat=function(t,w,h,px,disk)
  local x=((t*.11+.13)%1.27-.13)*w
  local y=(.88+.012*math.sin(t*4))*h
  local size=math.max(4,w*.052)
  disk(x,y,size,math.max(1.2,h*.021),8)
  disk(x+size,y-2,1.5,1.7,9)
  px(x-size,y+2,9)
  for i=-3,3 do
    px(x+i*size/4,y-3,9)
    px(x+i*size/4+math.sin(t*8+i)*2,y+3,7)
  end
end
effects.qixi=function(t,w,h,px)
  for i=1,24 do
    local x=(i*71%233)/233*w
    local y=(i*37%100)/100*h*.42
    if math.sin(t*3+i)>.15 then px(x,y,9) else px(x,y,5) end
  end
  local x=(t*.12%1)*w
  for i=0,4 do px(x-i,.12*h+math.sin((x-i)/w*math.pi)*.11*h,i==0 and 9 or 7) end
end
effects.mid_autumn=function(t,w,h,_,disk)
  local phase=(t*.10)%1
  local y=(.42-.28*math.sin(phase*math.pi))*h
  disk(.85*w,y,math.max(2,w*.035),math.max(2,h*.067),9)
  disk(.858*w,y+h*.012,math.max(1,w*.018),math.max(1,h*.031),7)
end
effects.double_ninth=function(t,w,h,px)
  for i=1,24 do
    local y=(i*23+t*h*.18)%h
    local x=(i*47+math.sin(t*1.5+i)*w*.06+y*.30)%w
    px(x,y,9); px(x+1,y+1,8)
  end
end
effects.winter_solstice=function(t,w,h,px)
  for i=1,math.floor(w/2) do
    local y=(i*29+t*(5+i%7))%h
    local x=(i*53+math.sin(t+i)*3+y*.12)%w
    px(x,y,7)
    if i%8==0 then px(x+1,y,7);px(x,y+1,7) end
  end
end
function M.scene_effect(season,light,festival)
  if M.supports(festival) then return festival end
  if season=="summer" and light.dark and not light.dawn then return "summer_fireflies" end
  -- After local midnight it is still summer night; fade out when dawn begins.
  if season=="summer" and light.dark and light.glow<.3 then return "summer_fireflies" end
  if season=="autumn" then return "autumn_leaves" end
  if season=="winter" then return "winter_snow" end
end
effects.summer_fireflies=function(t,w,h,px)
  for i=1,22 do
    local x=(i*67%139)/139
    local drift=math.sin(t*.53+i*.9)*1.8
    local y=.68+(i*31%41)/180+math.sin(t*.67+i)*.025
    local flash=math.sin(t*1.35+i*1.71)
    if flash>.45 then px(x*w+drift,y*h,flash>.88 and 13 or 14) end
  end
end
effects.autumn_leaves=function(t,w,h,px)
  for i=1,math.max(8,math.floor(w*.16)) do
    local y=(i*31+t*(3+i%5))%(h*.84)
    local x=(i*53+y*.56+math.sin(t*1.2+i)*2)%w
    local c=i%3==0 and 9 or 15
    px(x,y,c)
    if i%3~=0 then px(x+1,y+(math.sin(t+i)>.25 and 1 or 0),i%2==0 and 14 or 15) end
  end
end
effects.winter_snow=function(t,w,h,px)
  for i=1,math.max(10,math.floor(w*.34)) do
    local close=i%6==0
    local y=(i*23+t*(close and 2.8 or 4+i%4))%h
    local x=(i*47+math.sin(t*.62+i)*(close and 3 or 1.1)+y*.10)%w
    px(x,y,close and 16 or 17)
    if close then px(x+1,y,16); px(x,y+1,17) end
  end
end
return M

