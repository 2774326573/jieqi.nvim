-- Layered silhouettes scaled by scene depth, with separate arms and clothing.
local sin=math.sin
local arrival=require("jieqi.arrival")
local function portrait(d,x,y,dir,coat,h,blink)
  local big=h>=.285
  local pixels=big and {
    "...HHHHHH...", "..HHLHHHHH..", ".HLHHHHHHHH.", ".HHHHHHHHHHH",
    ".HHHHSShHSS.", ".HHSSSSSSHS.", "..HSSSSSSHS.", "...HSSZSSSS.",
    "....SSSSMH..", "...RGGGGGG..",
  } or {
    "..HHHHH..", ".HLHHHHH.", ".HHHSHSH.", ".HHSSSHS.", "..HSSSSS.", "...SZSM..", "..RGGGG..",
  }
  local role={H=18,L=19,S=21,Z=16,M=blink and 21 or 8,R=coat,G=14,h=21}
  local cx,cy=math.floor(x*183+.5),math.floor((y-h*.866)*105+.5)
  for j,line in ipairs(pixels) do
    local yy=cy+j-math.floor(#pixels/2)-1
    if yy>=0 and yy<106 then
      for i=1,#line do
        local col=role[line:sub(i,i)]
        local xx=cx+dir*(i-math.floor(#line/2)-1)
        if col and xx>=0 and xx<184 then d.p[yy*184+xx]=col end
      end
    end
  end
end

return function(d,x,y,h,coat,accent,face,t,pose,dir,gait)
  local l,g,e=d.l,d.g,d.e
  local ground=y
  y=arrival.feet(d.drop_time,ground)
  local s=h*(d.figure_width or .59)
  local facing=dir or (pose=="ladle" and -1 or 1)
  local phase=(t or 0)*7
  local swing=gait and gait.swing or 0
  local bob=gait and math.abs(swing)*.021 or (pose=="walk" and math.abs(sin(phase))*.025 or 0)
  local action=sin(phase*.36+.41*sin(phase*.13))
  local lean=(pose=="sew" or pose=="ladle" or pose=="serve") and .073*(1+action)
    or pose=="row" and .11*sin((t or 0)*4+x*8) or 0
  local function p(a,b)
    return x+(a+lean*math.max(0,b-.36)*2)*s*facing,y-(b+(b>.29 and bob or 0))*h
  end
  local function line(c,a,b,f,j,w)
    local ax,ay=p(a,b)
    local bx,by=p(f,j)
    l(c,ax,ay,bx,by,w*s)
  end
  local function oval(c,a,b,rx,ry)
    local ax,ay=p(a,b);e(c,ax,ay,rx*s,ry*h)
  end
  local function shape(c,...)
    local points={...}
    for i=1,#points,2 do points[i],points[i+1]=p(points[i],points[i+1]) end
    g(c,unpack(points))
  end
  local stride=gait and swing*.22 or (pose=="walk" and sin(phase)*.26 or 0)
  local lift1=pose=="walk" and math.max(0,math.cos(phase))*.12 or 0
  local lift2=pose=="walk" and math.max(0,-math.cos(phase))*.12 or 0
  if pose~="row" then
    local shadow=math.max(.15,1-(ground-y)*1.35)
    local width=d.figure_width and s/.59 or h
    e(8,x+width*.078,ground+h*.010,width*.235*shadow,h*.031*shadow)
    e(12,x+width*.03,ground+h*.003,width*.144*shadow,h*.023*shadow)
    if gait then
      for i=1,2 do
        local foot=gait.feet[i]
        local hx,hy=x+(i==1 and -.106 or .106)*s,y-(.365+bob)*h
        local ax,ay=foot.x,foot.y-foot.h*.042-foot.lift
        local kx,ky=(hx+ax)/2+facing*foot.lift*.25,(hy+ay)/2-foot.lift*.23
        local color=i==1 and 18 or 19
        l(color,hx,hy,kx,ky,s*.105)
        l(color,kx,ky,ax,ay,s*.091)
        l(8,ax-facing*foot.h*.039,ay,ax+facing*foot.h*.063,ay,foot.h*.037)
      end
    else
      line(18,-.16,.39,-.20-stride,.055+lift1,.092)
      line(19,.14,.39,.22+stride,.046+lift2,.096)
      line(8,-.24-stride,.040+lift1,-.07-stride,.040+lift1,.060)
      line(8,.15+stride,.035+lift2,.36+stride,.035+lift2,.059)
    end
  end
  shape(accent,-.22,.756,.20,.745,.32,.427,.21,.313,-.26,.33,-.31,.46)
  shape(coat,-.17,.737,.156,.716,.25,.408,.10,.347,-.23,.375,-.25,.48)
  line(accent,-.19,.401,.18,.365,.025)
  line(accent,.058,.675,.077,.414,.023)
  oval(11,.108,.56,.017,.015);oval(11,.119,.48,.017,.015)
  local function arm(side,ax,ay)
    local ex,ey=(ax+.26*side)*.53,(ay+.68)*.5-.072
    line(accent,.17*side,.68,ex,ey,.077)
    line(coat,ex,ey,ax,ay,.068)
    oval(21,ax,ay,.068,.043)
  end
  if pose=="row" then
    local pull=sin((t or 0)*4+x*8)*.19
    arm(-1,.10+pull,.51)
    arm(1,.43+pull-lean*.36,.54)
  elseif pose=="greet" then
    local up=.55+.105*action
    arm(-1,.19,up)
    arm(1,.28,up+.035)
    line(14,.12,up,.32,up+.04,.03)
  else
    arm(-1,-.31+stride,.43+.062*math.abs(swing))
    local ax,ay=.34-stride,.44+.06*math.abs(swing)
    local reach=gait and gait.hand and math.abs(gait.hand) or 1
    if pose=="hang" or pose=="wave" then
      ax,ay=.44+.14*action,.82+.11*sin(phase*.65)
      if pose=="wave" and gait then
        ay=.44+(ay-.44)*gait.wave
      end
      if pose=="hang" then
        line(14,ax,ay,ax,ay-.21,.034)
        oval(13,ax,ay-.17,.099,.104)
      end
    elseif pose=="sew" then
      ax,ay=.47+.13*action,.606+.17*action
      local hx,hy=p(ax,ay)
      l(17,.46,.77,hx,hy,.0033)
      line(11,ax-.042,ay-.06,ax+.067,ay+.087,.018)
    elseif pose=="serve" then
      ax,ay=.50+.167*action,.50-.11*action
      line(17,ax-.20,ay+.05,ax+.25,ay+.05,.035)
      oval(14,ax+.052,ay+.111,.14,.057)
      oval(11,ax+.052,ay+.128,.07,.02)
    elseif pose=="ladle" then
      ax,ay=.44+.065*action,.640-.040*action
      local hx,hy=p(ax,ay)
      local u,v=.694-.018*action,.656+.038*action
      l(11,hx,hy,u,v,.010)
      e(8,u,v,.015,.013)
      e(17,u,v-.009,.010,.009)
    elseif pose=="cane" then
      ax,ay=.48+(gait and swing or action)*.12,.46
      line(22,ax,ay,ax+.14,.018,.049)
    elseif pose=="umbrella" then
      ax,ay=.35*reach,.52
    elseif pose=="lantern" then
      ax,ay=.46*reach-.35*stride,.58+.05*action
      local u=ax+.09*swing+.047*action
      line(14,ax,ay,u,ay-.14,.024)
      oval(13,u,ay-.205,.126,.113)
      oval(14,u,ay-.205,.057,.09)
      line(14,u,ay-.31,u+.048*action,ay-.39,.021)
    elseif pose=="flag" then
      ax,ay=.42*reach-.32*stride,.53+.087*action
      line(11,ax,ay-.12,ax+.08,ay+.54,.025)
      shape(13,ax+.08,ay+.54,ax+.43,ay+.475+.047*action,ax+.05,ay+.35)
    elseif pose=="flower" then
      ax,ay=.39*reach-.32*stride,.50+.064*action
      line(23,ax,ay,ax+.11,ay+.23,.027)
      oval(13,ax+.11,ay+.23,.12,.10)
      oval(14,ax+.11,ay+.23,.052,.044)
    elseif pose=="gift" then
      ax,ay=.40*reach-.25*stride,.47+.044*action
      shape(13,ax-.12,ay,ax+.19,ay,ax+.19,ay+.19,ax-.12,ay+.19)
      line(14,ax+.03,ay,ax+.03,ay+.22,.022)
      line(14,ax-.12,ay+.13,ax+.19,ay+.13,.022)
    end
    arm(1,ax,ay)
  end
  oval(face,.017,.797,.201,.065)
  oval(21,.018,.854,.172,.106)
  oval(8,-.036,.923,.181,.082)
  shape(18,-.204,.908,-.163,.986,.088,1.008,.157,.934,.050,.911)
  oval(21,.117,.856,.079,.059)
  oval(18,.148,.878,.034,.021)
  if h>=.18 then
    oval(22,-.146,.867,.038,.046)
    oval(18,.106,.865,.033,.033)
    line(8,.100,.806,.168,.808,.014)
    line(11,-.128,.966,-.036,.980,.016)
    line(11,-.174,.714,-.113,.709,.018)
    line(11,-.210,.394,.04,.371,.015)
    oval(17,.085,.614,.023,.018)
    oval(17,.085,.528,.023,.018)
  end
  line(face,-.16,.768,.18,.751,.045)
  shape(face,.08,.754,.17,.749,.256,.613,.147,.622)
  if d.p and (d.actor_time or d.drop_time) and h>=.205 then
    local cx,cy=p(0,.866)
    portrait(d,cx,cy+h*.866,facing,coat,h,((t or 0)+coat*.7)%4.7<.16)
  end
end
