local path=require("jieqi.scene_path")
local cycle=require("jieqi.festival_cycle")
local gait=require("jieqi.scene_gait")
local arrival=require("jieqi.arrival")
-- Original character-grid scenery. No third-party artwork or image files.
local M={}
local floor,abs,sin,pi=math.floor,math.abs,math.sin,math.pi
local function cap(t) return math.min(1,math.max(0,t)) end
local function mix(a,b,t)
  local n,m=tonumber(a:sub(2),16),tonumber(b:sub(2),16)
  local function channel(p)
    local x,y=floor(n/p)%256,floor(m/p)%256
    return floor(x+(y-x)*t+.5)
  end
  return ("#%02X%02X%02X"):format(channel(65536),channel(256),channel(1))
end
M.mix=mix
function M.lamp_strength(view, light)
  local dusk=cap((.59-light.daylight)/.46)
  if view.stage=="festival" then return dusk end
  -- Let the city's daylight change independently of cultural midnight.
  -- Keep the same lamp intensity on either side of each calendar boundary.
  local function ramp(t)
    t=cap(t)
    return t*t*(3-2*t)
  end
  local day=view.day or 0
  if view.stage=="setup" then
    local fade_in=ramp(day*16)
    local fade_full=ramp((day-15/16)*16)
    return dusk*(.12+.45*fade_in+.43*fade_full)
  end
  if view.stage=="depart" then return dusk*(1-.88*ramp(day*16)) end
  return dusk*.12
end
function M.palette(view, light)
  local day=light.daylight
  local lamp=M.lamp_strength(view,light)
  local function b(a,c) return mix(a,c,day) end
  return {
    b("#161B30","#839BAD"), b("#29334A","#B4BCC0"), -- sky; horizon
    b("#292536","#65777F"), b("#302335","#638187"), -- distant wall; roof
    b("#412C34","#A56B54"), b("#4B2C33","#B37D56"), -- facade planes
    b("#332839","#726966"), b("#201D2A","#514854"), -- shade; planks
    b("#342D3A","#858785"), b("#3A3039","#969186"), -- road
    b("#644344","#B09476"), b("#433341","#72676A"), -- grout
    mix(b("#982F43","#BD514D"),"#FE7A4B",lamp*.63), -- lantern paper 13
    mix(b("#A05654","#D99075"),"#FFD899",lamp), -- lantern core 14
    b("#642D3F","#903E40"), b("#746050","#A78662"), -- edge; lattice
    mix(b("#6B423D","#BA9B82"),"#FFE3A2",lamp*.88), -- shop light
    b("#191C2C","#435A63"), b("#3C465A","#6B8288"), -- silhouettes 18,19
    b("#5F4650","#A15B4B"), b("#95715C","#C79A7C"), -- robe, face
    b("#685040","#A08A74"), b("#51455D","#7B6B90"), -- timber and robe 22,23
    mix(b("#4B3639","#AE967E"),"#B37350",lamp*.72), -- pools of light 24
  }
end
local function ell(x,y,cx,cy,rx,ry)
  return ((x-cx)/rx)^2+((y-cy)/ry)^2
end
local function inside(x,y,a,b,c,d)
  return x>=a and x<=c and y>=b and y<=d
end
local lamps={
 { .09,.255,.056,.083 },{ .24,.302,.039,.060 },{ .358,.320,.024,.038 },
 { .635,.321,.024,.040 },{ .760,.290,.041,.064 },{ .912,.238,.057,.091 },
 { .050,.48,.036,.051 },{ .947,.43,.036,.054 },
}
local function decor(progress,stage,t)
  local out={}
  local festival=stage=="festival"
  for i,shape in ipairs(lamps) do
    local mounted=festival or
      (stage=="depart" and i%3==1 and progress>.24) or
      (stage=="setup" and progress>(i==1 and .45 or .49+i*.046))
    local sway=t and sin(t*.68+i)*.003 or 0
    out[i]={shape[1]+sway, shape[2], shape[3], shape[4], mounted}
  end
  return out
end
local function figures(view,light,t)
  local out={}
  if view.stage=="festival" then
    out={
      {.40,.76,.086,19,"walk"},{.445,.65,.048,23,"walk"},
      {.55,.65,.052,19,"walk"},{.62,.79,.105,20,"carry"},
      {.69,.69,.067,23,"walk"},{.31,.80,.110,19,"walk"},
      {.746,.902,.170,20,"carry"},
    }
    if light.daylight>.55 or view.day<.29 or view.day>.93 then
      table.remove(out,2); table.remove(out,3)
    end
  elseif view.stage=="depart" then
    out={{.82,.83,.14,19,"lower"},{.72,.70,.062,23,"carry"}}
  else
    out={{.182,.82,.14,20,"hang"},{.28,.73,.085,19,"carry"}}
    if view.near<.30 then out={} end
  end
  if view.actor_time then
    for i,f in ipairs(out) do
      local x,y,h=unpack(f)
      local station=f[5]=="hang" or f[5]=="lower"
      local far={.5+(x-.5)*.53,math.max(.60,y-.128),h*.83}
      local near={x,y,h*1.15}
      f[1],f[2],f[3],f[6],f[7]=path.walk(view.actor_time,view.actor_seed,far,near,i*.29,station)
      if station and f[7] then f[5]="walk" end
    end
  elseif view.drop_time then
    for _,f in ipairs(out) do
      f.ground=f[2]
      f[2]=arrival.feet(view.drop_time,f.ground)
      f[3]=f[3]*1.15
    end
  elseif t then
    for i,f in ipairs(out) do
      if f[5]=="walk" or f[5]=="carry" then
        local x,y,h=unpack(f)
        local to={cap(x+(x<.5 and -.105 or .094)),math.min(.965,y+.142),h*(y<.82 and 1.58 or 1.20)}
        local from={x,y,h}
        local k,moving
        f[1],f[2],f[3],f[6],moving,k=path.track(t,from,to,(6.0+i*.31)/path.walk_speed,i*.29)
        f[7]=gait.sample(from,to,k)
      end
    end
  end
  table.sort(out,function(a,b) return a[2]<b[2] end)
  return out
end
local function person(x,y,f,t)
  local cx,feet,h,robe,action,dir,walk=unpack(f)
  local a=(x-cx)/h*(dir or 1)
  local b=(feet-y)/h
  if ell(a,f.ground and (f.ground-y)/h or b,.11,-.011,.40,.036)<1 then return 8 end
  if abs(a)>.64 or b<-.34 or b>1.35 then return end
  local swing=walk and walk.swing or 0
  if b>.29 then b=b-.026*abs(swing) end
  if ell(a,b,-.02,.947,.13,.048)<1 then return 18 end
  if ell(a,b,.015,.854,.116,.105)<1 then
    if ell(a,b,.063,.877,.021,.020)<1 then return 18 end
    return b>.91 and 18 or 21
  end
  if action=="hang" or action=="lower" then
    local reach=action=="hang" and (t and (.94+.06*sin(t*2)) or 1) or (.78+.10*sin((t or 0)*2))
    if a>.07 and a<.35 and abs(b-(.61+(a-.07)*(reach-.60)/.28))<.078 then return robe end
    if ell(a,b,.35,reach,.087,.106)<1 then return action=="hang" and 13 or 15 end
  elseif action=="carry" then
    local sway=walk and (walk.swing*.053+.22*(abs(walk.hand or 1)-1)) or 0
    if ell(a,b,.29+sway,.31,.098,.121)<1 then
      return ell(a,b,.27+sway,.318,.037,.079)<1 and 14 or 13
    end
    if a>.06 and a<.36 and abs(b-(.61-a*.66))<.068 then return robe end
  end
  if b>.39 and b<.65 then
    local arm=.12+(.65-b)*(.35+.52*swing)
    if abs(a+arm)<.051 or (action=="walk" and abs(a-.12-(.65-b)*(.35-.52*swing))<.051) then return robe end
  end
  if b>.70 and b<.77 and abs(a)<.142 then return 16 end
  if b>.25 and b<.74 and abs(a)<(.247-b*.16) then
    if b<.30 or abs(a-.047)<.023 then return 15 end
    return a<-.06 and 18 or robe
  end
  if walk then
    for i=2,1,-1 do
      local foot=walk.feet[i]
      local ay=foot.y-foot.lift-foot.h*.037
      local hy=feet-h*.28
      local hx=cx+(i==1 and -.087 or .087)*h
      if abs(y-ay)<foot.h*.034 and abs(x-foot.x-(dir or 1)*foot.h*.020)<foot.h*.071 then return 8 end
      if y>=hy and y<=ay and abs(x-(hx+(foot.x-hx)*(y-hy)/math.max(.0001,ay-hy)))<h*.052 then
        return i==1 and 18 or 19
      end
    end
  elseif b>=0 and b<=.26 and abs(abs(a)-.106)<.057 then
    return b<.050 and 8 or (a<0 and 18 or 19)
  end
end
function M.sample(view,light,t)
  local lamps_here=decor(view.near,view.stage,view.ambient or t)
  if view.ambient and view.near>.62 then
    lamps_here[7],lamps_here[8]=nil,nil
  end
  local people=figures(view,light,t)
  local glow=M.lamp_strength(view,light)
  local scale=cycle.zoom(view)
  return function(sx,sy)
    local x=.50+(sx-.50)/scale
    local y=.53+(sy-.53)/scale
    local ad=abs(x-.5)
    local horizon=.51
    local left=x<.5
    local col
    if y<horizon then
      col=y<.34 and 1 or 2
      local side=ad>(.071+(.53-y)*.44)
      local eave=.344-ad*.430+.013*sin(ad*27)
      if side then
        if y>eave then col=(left and 5 or 6) end
        if y>eave and y<eave+.044 then
          col=(floor(x*115)%5==0) and 3 or 4
          if y>eave+.033 then col=8 end
        end
        if y>eave+.048 then
          local z=(x*9)%1
          if z<.058 then col=8
          elseif z>.15 and z<.78 and y<.468 then
            col=(floor(x*129)%4==0 or floor(y*86)%4==0) and 16 or ((z<.60 and glow>.18) and 17 or 7)
          end
          if (col==5 or col==6) and y>.374 then
            local row=floor((y-eave)*43)
            if (y-eave)*43%1<.083 or (x*37+row*.53)%1<.061 then col=22 end
          end
          if y>.467 and y<.482 then col=22 end
        end
      elseif y>.389 and y<.53 and ad<.092 then
        -- End of the lantern lane, held in the distance.
        col=(y<.414+.24*ad) and 4 or (((floor(x*98)%6)==0) and 8 or 3)
        if ad<.023 and y>.447 then col=17 end
      end
    else
      local v=cap((y-horizon)/(.98-horizon))
      local edge=.090+v*.40
      if ad<edge then
        col=(floor(x*21+floor((1-v)^2*27)*.47)%4==0) and 9 or 10
        if ((1-v)^2*28)%1<.12 or ((x-.5)/(edge+.02)*9+floor((1-v)^2*28)*.5)%1<.11 then col=12 end
        if glow>.16 and ((ell(x,y,.22,.79,.11,.21)<1) or (ell(x,y,.79,.79,.12,.22)<1))
          and (floor(y*79)%3~=0) then col=24 end
      else
        col=(floor(y*125)%6==1) and 12 or ((left and 5) or 7)
      end
      if y>.60 and y<.66 and (x<.17 or x>.84) then col=y<.615 and 22 or 8 end
    end
    -- Timber stall frames and a continuous string across the street.
    if abs(y-(.174+.108*(1-(2*ad)^1.55)))<.0075 then col=8 end
    if inside(x,y,.119,.095,.131,.756) or inside(x,y,.868,.095,.881,.736) then col=22 end
    if inside(x,y,.115,.096,.886,.112) then col=8 end
    if inside(x,y,.12,.106,.88,.117) then col=16 end
    -- One tall stall edge gives a strong close-up anchor, not a detached icon.
    if x>.83 and y>.62 and y<.78 then
      if y<.645 then col=22
      elseif y>.656 and y<.682 then col=8
      elseif y>.715 and y<.754 and ((x-.835)*49)%1<.19 then col=17
      end
    end
    for _,l in ipairs(lamps_here) do
      local cx,cy,rx,ry,mounted=unpack(l)
      if mounted then
        if abs(x-cx)<.006 and y>cy-ry-.036 and y<cy-ry then col=22 end
        local e=ell(x,y,cx,cy,rx,ry)
        if glow>.38 and e<1.75 and e>=1 and col~=1 then col=24 end
        if e<1 then
          col=e>.76 and 15 or (((x-cx)/rx+.9)*4.8%1<.17 and 15 or 13)
          if e<.30 and ((x-cx)/rx+.9)*4.8%1>.19 then col=14 end
        end
        if abs(x-cx)<rx*.53 and (abs(y-(cy-ry*.91))<.008 or abs(y-(cy+ry*.90))<.008) then col=16 end
        if y>cy+ry and y<cy+ry+.035 and abs(x-cx)<rx*.33 and
           ((x-cx)/rx*9.2+.5)%1<.49 then col=14 end
      end
    end
    -- Lamps on preparation tables / crates once they have come down.
    if view.stage~="festival" then
      if (x<.14 and y>.675 and y<.732) then col=(y<.689 and 22 or 8) end
      if x<.135 and y>.630 and y<.675 and floor(x*90)%4~=0 then col=13 end
      if view.stage=="depart" and x>.86 and y>.738 and y<.803 then col=y<.751 and 16 or 8 end
    end
    for _,f in ipairs(people) do col=person(x,y,f,view.actor_time or t) or col end
    if (x<.037 or x>.959) and y>.62 and y<.90 then
      col=(y<.653 or (y-.653)*31%1<.1) and 22 or 8
      if x<.037 and x>.026 then col=16 end
      if x>.959 and x<.970 then col=16 end
    end
    return col
  end
end
return M
