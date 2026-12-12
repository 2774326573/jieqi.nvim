-- Layered silhouettes scaled by scene depth, with separate arms and clothing.
local sin=math.sin
return function(d,x,y,h,coat,accent,face,t,pose,dir,gait)
  local l,g,e=d.l,d.g,d.e
  local s=h*.59
  local facing=dir or 1
  local phase=(t or 0)*7
  local swing=gait and gait.swing or 0
  local bob=gait and math.abs(swing)*.021 or (pose=="walk" and math.abs(sin(phase))*.025 or 0)
  local function p(a,b) return x+a*s*facing,y-(b+(b>.29 and bob or 0))*h end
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
    e(8,x+h*.078,y+h*.010,h*.235,h*.031)
    e(12,x+h*.03,y+h*.003,h*.144,h*.023)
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
  if pose=="hang" or pose=="serve" or pose=="sew" or pose=="cane" then
    local action=sin(phase*.49)
    local ax,ay=.51,.949+action*.065
    if pose=="serve" then ax,ay=.58+action*.08,.553+action*.04 end
    if pose=="sew" then ax,ay=.51,.51+action*.13 end
    if pose=="cane" then ax,ay=.48+(gait and swing or action)*.08,.46; line(22,ax,ay,ax+.14,.018,.049) end
    line(accent,.176,.68,ax*.75,(.68+ay)*.50,.074)
    line(coat,ax*.75,(.68+ay)*.50,ax,ay-.025,.066)
    oval(21,ax,ay,.064,.040)
    line(accent,-.20,.68,-.29,.482,.066)
    oval(21,-.28,.467,.062,.035)
  elseif pose=="row" then
    local pull=sin((t or 0)*4+x*8)*.19
    line(accent,-.19,.68,.10+pull,.51,.078)
    line(coat,.15,.69,.40+pull,.55,.072)
    oval(21,.43+pull,.54,.073,.040)
  else
    line(accent,-.20,.69,-.36+stride,.46,.068)
    line(coat,.185,.68,.365-stride,.49,.070)
    oval(21,.37-stride,.465,.061,.034)
  end
  oval(face,.017,.797,.201,.065)
  oval(21,.018,.854,.172,.106)
  oval(8,-.036,.923,.181,.082)
  shape(18,-.204,.908,-.163,.986,.088,1.008,.157,.934,.050,.911)
  oval(21,.117,.856,.079,.059)
  oval(18,.148,.878,.034,.021)
  line(face,-.16,.768,.18,.751,.045)
  shape(face,.08,.754,.17,.749,.256,.613,.147,.622)
end
