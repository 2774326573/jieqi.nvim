-- Layered silhouettes scaled by scene depth, with separate arms and clothing.
local sin=math.sin
return function(d,x,y,h,coat,accent,face,t,pose)
  local l,g,e=d.l,d.g,d.e
  local s=h*.59
  local function p(a,b) return x+a*s,y-b*h end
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
  local stride=pose~="walk" and 0 or sin((t or .35)*3+x*4)*.078
  oval(12,.10,-.014,.38,.035)
  line(18,-.16,.39,-.24-stride,.055,.092)
  line(19,.14,.39,.23+stride,.046,.096)
  line(8,-.31-stride,.040,-.10-stride,.040,.060)
  line(8,.14+stride,.035,.38+stride,.035,.059)
  shape(accent,-.22,.756,.20,.745,.32,.427,.21,.313,-.26,.33,-.31,.46)
  shape(coat,-.17,.737,.156,.716,.25,.408,.10,.347,-.23,.375,-.25,.48)
  line(accent,-.19,.401,.18,.365,.025)
  line(accent,.058,.675,.077,.414,.023)
  oval(11,.108,.56,.017,.015);oval(11,.119,.48,.017,.015)
  if pose=="hang" then
    line(accent,.176,.68,.42,.735,.074)
    line(coat,.42,.73,.51,.924,.066)
    oval(21,.51,.949,.064,.040)
    line(accent,-.20,.68,-.29,.482,.066)
    oval(21,-.28,.467,.062,.035)
  elseif pose=="row" then
    line(accent,-.19,.68,.10,.51,.078)
    line(coat,.15,.69,.40,.55,.072)
    oval(21,.43,.54,.073,.040)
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
