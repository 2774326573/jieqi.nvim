-- Sparse colour overlays for the eight calendar festivals.
local M={}
local tau=math.pi*2
local effects={}
function M.frame(id,t,w,h,sky)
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
  effect(t,w,h,pixel,disk,sky)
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
local air=require("jieqi.wind")
local snow=require("jieqi.snow")
local arrival=require("jieqi.arrival")
local noise,drift=air.noise,air.drift
local sin,floor=math.sin,math.floor

function M.scene_effect(season,light,festival,sky)
  if M.supports(festival) and not (sky and festival=="winter_solstice") then return festival end
  if sky then
    if sky.kind=="snow" then return "winter_snow" end
    if sky.kind=="rain" or sky.kind=="storm" then return "local_rain" end
    if sky.kind=="waiting" or sky.kind=="fog" or (sky.kind=="cloud" and sky.cover>=.9) then return "local_"..sky.kind end
    if season=="winter" then return sky.kind=="clear" and (light.dark and "stars" or "birds") or "local_cloud" end
  end
  if season=="spring" then return "spring_petals" end
  if season=="summer" then return light.dark and "summer_fireflies" or "birds" end
  if season=="autumn" then return "autumn_leaves" end
  if season=="winter" then return "winter_snow" end
end

function M.continuous(id,sky)
  if sky then
    if sky.kind=="clear" and (id=="winter_solstice" or id=="christmas") then return false end
    return sky.kind~="waiting"
  end
  return snow.active(id) or id=="spring_petals" or id=="summer_fireflies"
    or id=="birds" or id=="autumn_leaves"
end

-- Petals glide, while heavier leaves tumble. Change shape and colour per flight.
local function foliage(t,w,h,px,sky,petal)
  local gust=.074*drift(t/4.8,85)+.034*drift(t/2.3,342)
  local wind=sky and sky.wind or .32
  for i=1,math.min(84,math.max(18,floor(w*.34))) do
    local depth=noise(i+24)
    local duration=(petal and 15 or 11)/(1+depth)
    local age=t/duration+noise(i+97)
    local p=age%1
    local seed=i*173.1+floor(age)*39.7
    local phase=noise(seed)*tau+p*(12+noise(seed+13)*10)
    local x=noise(seed+2)*1.34-.17+(gust+.25*wind*(p-.5)+.027*sin(phase))*(.54+depth)
    local y=1.14*p-.07+.016*sin(phase*1.7)
    if noise(seed+61)>.2+.18*drift((t-p*duration)/6.2,455) then
      local face=sin(phase*1.54)
      local ink=face>0 and (petal and 17 or 9) or 15
      px(x*w,y*h,ink)
      if depth>.52 and math.abs(face)>.33 then
        px(x*w+(face>0 and 1 or -1),y*h+1,15)
        if not petal then px(x*w,y*h+1,ink) end
      end
    end
  end
end
effects.spring_petals=function(t,w,h,px,_,sky) foliage(t,w,h,px,sky,true) end
effects.autumn_leaves=function(t,w,h,px,_,sky) foliage(t,w,h,px,sky,false) end

effects.summer_fireflies=function(t,w,h,px)
  for i=1,math.max(18,floor(w*.26)) do
    local x=noise(i+11)+.061*drift(t/3.8,i*52)+.013*sin(t*1.41+i)
    local y=.61+noise(i+124)*.29+.045*drift(t/2.8,i*53+222)
    local glow=sin(t*(1.24+noise(i)*1.93)+i*2.41)+.53*drift(t/4.1,i*128)
    if glow>.19 then px(x*w,y*h,glow>.84 and 17 or 15) end
  end
end
effects.birds=function(t,w,h,px,_,sky)
  for i=1,4 do
    local age=t/(14+noise(i+39)*10)+i*.618
    local seed=floor(age)*79+i
    local x=age%1*1.2-.1
    if (sky and sky.wind<-.1) or (not sky and noise(seed+62)<.5) then x=1-x end
    local y=(.10+.24*noise(seed+34)+.027*sin(age*11+i))*h
    local wing=sin(t*(3.6+noise(seed)*2)+i)>.25 and -1 or 0
    px(x*w,y,18);px(x*w-1,y+wing,18);px(x*w+1,y+wing,18)
  end
end
effects.stars=function(t,w,h,px)
  for i=1,24 do
    if drift(t/(1.2+noise(i)),23*i)>.26 then px(noise(i+73)*w,noise(i+45)*h*.32,16) end
  end
end
effects.local_rain=function(t,w,h,px,_,sky)
  require("jieqi.sky").rain(sky,t,math.min(220,math.max(28,w*h/83)),function(x,y,depth,slope)
    local len=math.floor(1+depth*2.8+sky.amount)
    for i=0,len-1 do
      px(x*w-i*slope*w/h,y*h-i,i==0 and depth>.53 and 17 or 15)
    end
  end)
  -- A small fork in the distant sky, without a full-screen flash.
  local cycle=floor(t/14)
  local elapsed=t%14-2-9*noise(cycle+53)
  if sky.kind=="storm" and elapsed>=0 and elapsed<.28 then
    local x=(.14+.72*noise(cycle+78))*w
    for i=0,math.floor(h*.28) do
      x=x+(noise(cycle*73+i)-.5)*2.7
      px(x,h*.12+i,16)
      if i>h*.14 then px(x+(i-h*.14)*.7,h*.12+i,17) end
    end
  end
end
effects.winter_snow=function(t,w,h,px,_,sky)
  local count=math.max(24,math.min(240,math.floor(w*h/73)))
  if sky then count=math.floor(count*sky.amount) end
  snow.each(t,count,function(u,v,depth,_,size)
    local x,y=math.floor(u*w),math.floor(v*h)
    if depth==1 then
      px(x,y,15)
    elseif depth==2 then
      px(x,y,17)
      if size<.33 then px(x,y+1,15) end
    else
      px(x,y,16);px(x,y+1,16)
      if size<.33 then
        px(x-1,y,17);px(x+1,y,17);px(x,y-1,17)
      end
    end
  end,sky and sky.wind)
end
local function festival_fall(t,w,h,px)
  for i=1,math.max(15,math.floor(w*.45)) do
    local x=math.floor((i*.754877666%1)*w)
    local y=arrival.fall(i,t)*(h+3)
    if y>=0 and y<h then px(x,y,9);px(x,y+1,7) end
  end
end
effects.qingming=festival_fall
effects.double_ninth=festival_fall
effects.winter_solstice=effects.winter_snow
return M
