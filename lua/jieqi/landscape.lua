-- Continuous daylight and split foreground / middle / distant color roles.
local M={}
local sin,cos,floor,pi=math.sin,math.cos,math.floor,math.pi
local function clamp(t) return math.max(0,math.min(1,t)) end
local function ease(t) t=clamp(t); return t*t*(3-2*t) end
local function to_minute(t)
  if type(t)=="string" then
    local hh,mm=t:match("^(%d%d):(%d%d)$")
    if hh and tonumber(hh)<24 and tonumber(mm)<60 then return tonumber(hh)*60+tonumber(mm) end
  elseif type(t)=="number" then
    return t%1440
  end
end
local fallback={spring={380,1100},summer={330,1150},autumn={390,1080},winter={425,1030}}
local earthly={"子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"}
function M.shichen(t)
  local m=to_minute(t)
  return m and earthly[floor((m+60)%1440/120)+1].."时"
end
function M.light(season,time,rise,set)
  local t=to_minute(time) or 0
  local a,b=to_minute(rise),to_minute(set)
  if not a or not b or b-a<75 then a,b=unpack(fallback[season] or fallback.winter) end
  local day=t>=a and t<=b
  local p=clamp((t-a)/(b-a))
  local d=math.min((t-a)%1440,(a-t)%1440,(t-b)%1440,(b-t)%1440)
  local glow=0.88*(1-ease(d/70))
  local outside=math.min((a-t)%1440,(t-b)%1440)
  local midnight=.065+.065*(.5+.5*cos(2*pi*(t-20*60)/1440))
  local brightness=day and (.32+.68*sin(pi*p)^.60) or (midnight+(.32-midnight)*(1-ease(outside/115)))
  local edge=math.abs(t-a)<=math.abs(t-b) and "dawn" or "dusk"
  return {minute=t, daylight=brightness, glow=glow, progress=p, sun=day,
    edge=edge, dark=brightness<.33, dawn=t<=a or (day and p<.5)}
end
local function blend(a,b,t)
  local a1,b1=tonumber(a:sub(2),16),tonumber(b:sub(2),16)
  local function c(n)
    local x,y=floor(a1/n)%256,floor(b1/n)%256
    return floor(x+(y-x)*t+.5)
  end
  return ("#%02X%02X%02X"):format(c(65536),c(256),c(1))
end
-- distant haze, mid slopes (light/shade), forest, valley floor, bright edge
local neutral={
  spring={"#86A39D","#5E8773","#436356","#305147","#779D76","#C7D7AC"},
  summer={"#719A9E","#42787B","#345A68","#294F56","#648E89","#ACB99A"},
  autumn={"#9C91A2","#9A795B","#65566A","#5E4B46","#A58C75","#E3BC7E"},
  winter={"#9FB0C6","#8296B3","#586B8B","#32465F","#7D94AF","#DAE4E6"},
}
function M.palette(season,light)
  local tones=assert(neutral[season])
  local sun=light.daylight
  local function b(a,c) return blend(a,c,sun) end
  local function sky(a,c,red,amount) return blend(b(a,c),red,light.glow*amount) end
  local warm=light.edge=="dusk" and "#BD776C" or "#D99C85"
  return {
    sky("#101628","#6C9AAF","#705569",.18),  -- 1 zenith
    sky("#1A233A","#81ABBC","#917184",.32),  -- 2 upper
    sky("#27384D","#9DBFCC",warm,.64),        -- 3 lower sky
    sky("#34445A","#CBD7CE","#E2B48E",.82), -- 4 horizon
    b("#33475D",tones[1]),                    -- 5 distant ridge
    blend(b("#26364F",tones[2]),"#BC8B80",light.glow*.30), -- 6 lit slope
    b("#29324B",tones[3]),                    -- 7 shaded slope
    "#A54A50","#F3C884",                     -- 8/9 festive red/gold
    b("#15293D",tones[4]), b("#253A51",tones[5]), -- 10/11 foreground / valley
    blend(b("#58738F",tones[6]),"#E9B484",light.glow*.45), -- 12 thin lit edge
    "#E0E4A4","#B99B5F","#C47F47","#EEE5CF","#9EBDDA", -- 13–17 particles
    b("#293B52","#597584"),                   -- 18 distant trunks
    "#722E41","#D0DDD1","#D57C73",           -- 19–21 foreground props
    b("#36495A","#A8B8AD"),                   -- 22 mist
    b("#2C4651",season=="autumn" and "#AD8158" or "#6C9C98"), -- 23 foliage/water light
    b("#1D3244","#47767F"),                   -- 24 water depth
  }
end
local function hash(x,y)
  return (x*137+y*199+x*y*17+x*x*13+y*y*7)%257
end
function M.sample(season,light,width,height)
  local cols={}
  for gx=0,width-1 do
    local x=gx/width
    local a=.46+.047*sin(12*x+.6)+.026*cos(24*x)+.012*sin(55*x)
    local b=.57+.071*cos(9*x-.2)+.023*cos(28*x)+.018*sin(44*x)
    local c=.76+.045*sin(12*x)+.028*cos(22*x+.7)
    local valley=.86+.025*sin(17*x)
    local groove=cos(30*x+.8)+.55*cos(71*x)
    local edge=math.min(1,math.abs(x-.48)*2.65)
    local tx=gx% (6+floor(5*edge))
    local trees=c-(.05+edge*.065)*(1-math.min(math.abs(tx-3)/3,1))
    cols[gx]={x,a,b,c,valley,groove,trees}
  end
  local sunx=.11+light.progress*.77
  local suny=.46-.32*sin(pi*light.progress)
  return function(gx,gy)
    local y=gy/height
    local c=cols[gx]
    local x,a,b,near,valley,groove,tree=unpack(c)
    if y<a then
      if light.sun and ((x-sunx)/.023)^2+((y-suny)/.046)^2<1 then return 9 end
      if light.dark and light.glow<.22 and y<.34 and hash(gx,gy)<2 then return 16 end
      local yy=y+sin(x*13)*.014
      return yy>.37 and 4 or yy>.25 and 3 or yy>.13 and 2 or 1
    end
    if y<b then
      if season=="spring" and x>.28 and x<.92
          and math.abs(y-(b-.025-sin(x*21)*.005))<.012 then return 22 end
      if y-a<.014 and (season=="winter" or light.glow>.28) then return 12 end
      return 5
    end
    if y<tree then
      if season=="winter" and y-b<.036+.014*groove then return groove<0 and 6 or 12 end
      local direction=light.sun and (light.progress-.5)*.86*(light.daylight-.32) or 0
      return groove<.20+(y-b)*2+direction*cos(x*15) and 6 or 7
    end
    if y<near then
      if season=="autumn" and groove>.05 then return 23 end
      return 18
    end
    if y<valley then return 10 end
    if season=="summer" then
      local bank=.075+.12*(y-valley)
      if math.abs(x-(.40+.095*sin(y*7)))<bank then
        return hash(gx,gy)%23<3 and 23 or 24
      end
    end
    if season=="winter" then
      return y<valley+.025+.013*sin(x*32) and 17 or (groove<-.40 and 11 or 7)
    end
    return (groove<-.40 and 10 or (season=="spring" and hash(gx,gy)%73==0 and 21 or 11))
  end
end
return M
