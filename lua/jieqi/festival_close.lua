-- Original two-pixel terminal scenes. Color indices share the 24 slots used by
-- the lantern renderer, but each scene has its own architecture and silhouette.
local mix=require("jieqi.lantern_street").mix
local M={}
local spring_detail=require("jieqi.spring_detail")
local cycle=require("jieqi.festival_cycle")
local figure=require("jieqi.scene_figure")
local path=require("jieqi.scene_path")
local arrival=require("jieqi.arrival")
local sky=require("jieqi.sky")
local floor,abs,sin,cos=math.floor,math.abs,math.sin,math.cos
local function clamp(x) return math.max(0,math.min(1,x)) end
local colors={
  spring_festival={"8CA9B5","CEB39B","A26E5C","564353","8D5A52","A77256","602E39","3B242D","7B7776","9A8276","CBA87B","5C4850","D64B45","FBB777","913D4C","884F50","FFE0A3","222B3C","4C5867","B44949","C9916E","805743","846567","B78056"},
  qingming={"829CA2","BBCAC1","657F7D","405C61","79938C","506D6B","354F54","263E45","657D79","8C9F96","B8C7B5","506962","7FAD98","C3D5C0","578776","647977","D7E2D6","293D45","48616A","718780","B1B295","657A68","54767C","A7BEB8"},
  dragon_boat={"86B5C7","C8D9CC","668987","446E6C","52897C","8DB8A4","355958","2B4F4F","4B8D89","74AFA7","C1D7BB","407E7C","D55A44","F6D576","A73F3A","A97046","F7CB81","233D4A","486674","A34738","C58B63","825642","617847","A3DBD1"},
  qixi={"798AAE","B8ACC2","7C748D","44415F","826779","AD8994","59445B","382F4A","807886","9E8898","C5AFBB","67536B","AD739C","EDB9C8","6F527E","856280","F4D6AF","2A2B44","595274","A578A5","C6998D","806173","696992","CFABC1"},
  mid_autumn={"829BAC","D5BF9F","7C8770","4E5F59","8F8965","BA9F68","625F4D","353E3D","746D60","A29676","D4BF90","666951","B66E48","E6BB64","977443","807556","FFF0BC","25333C","57635A","AF825C","C6996D","82694F","63764D","F3D18A"},
  double_ninth={"87A0AA","D8C5A4","9E8F69","676754","B28F5E","CEA672","756047","434747","8C8372","AD9E80","DACC9F","6A6657","C47944","F8D675","A46A41","978052","F6DBA9","323C45","5C665B","977352","C49973","7E694F","75804E","DFC679"},
  winter_solstice={"85A5BA","C0D1DB","667E93","3E526A","966955","BF8B63","664D49","3F3945","7F7E82","A09387","CCBAAA","605B67","BB604A","F6B87A","975A4B","997962","FFF1D6","2C394E","56627A","A46D5C","BD8F75","795D54","787183","D9EAF3"},
}
local function shade(x,f)
  local n=tonumber(x,16)
  local function c(d) return floor((floor(n/d)%256)*f+.5) end
  return ("#%02x%02x%02x"):format(c(65536),c(256),c(1))
end
function M.palette(v,light)
  local target=colors[v.id]
  local pal={}
  local dusk=clamp((.56-light.daylight)/.40)
  local festive=v.id=="spring_festival" or v.id=="mid_autumn" or v.id=="winter_solstice" or v.id=="qixi"
  local warm=({spring_festival="#FFAA63",mid_autumn="#FFE1A0",winter_solstice="#FFCC8B",qixi="#FFD9AB"})[v.id]
  local step=clamp((v.near-.4)/.6)
  for i,c in ipairs(target) do
    local night=mix(shade(c,i<5 and .36 or .39),i<5 and "#283453" or "#292636",.36)
    pal[i]=mix(night,"#"..c,light.daylight)
  end
  if festive then
    for _,i in ipairs({13,14,16,17}) do
      pal[i]=mix(pal[i],warm,dusk*step*(i==17 and .94 or i==14 and .70 or .34))
    end
  end
  if v.id=="mid_autumn" then pal[24]=mix(pal[24],"#FFF2C3",dusk*.90) end
  if v.id=="winter_solstice" then
    pal[24]=mix(pal[24],"#AEC9E1",dusk*.55)
    pal[6]=mix(pal[6],"#C78A69",.36+dusk*.20)
    pal[10]=mix(pal[10],"#AB765C",.42+dusk*.22)
  end
  if v.cue=="midnight" then
    pal[24]="#F4868C"
  end
  return pal
end
-- Rasterize a normalised set with inexpensive bounded primitives. The camera
-- samples this plate; it never moves the dashboard text or its hit targets.
local X,Y=184,106
local function painter()
  local p={}
  local function region(c,x0,y0,x1,y1,inside)
    local l,r=math.max(0,math.ceil(x0*(X-1))),math.min(X-1,floor(x1*(X-1)))
    local a,b=math.max(0,math.ceil(y0*(Y-1))),math.min(Y-1,floor(y1*(Y-1)))
    for j=a,b do
      local y=j/(Y-1)
      for i=l,r do
        if not inside or inside(i/(X-1),y) then p[j*X+i]=c end
      end
    end
  end
  local function rect(c,x,y,w,h) region(c,x,y,x+w,y+h) end
  local function ell(c,x,y,w,h)
    region(c,x-w,y-h,x+w,y+h,function(a,b) return ((a-x)/w)^2+((b-y)/h)^2<=1 end)
  end
  local function poly(c,...)
    local q={...}; local xmin,ymin,xmax,ymax=1,1,0,0
    for i=1,#q,2 do
      xmin,ymin=math.min(xmin,q[i]),math.min(ymin,q[i+1])
      xmax,ymax=math.max(xmax,q[i]),math.max(ymax,q[i+1])
    end
    region(c,xmin,ymin,xmax,ymax,function(x,y)
      local hit=false
      local j=#q-1
      for i=1,#q,2 do
        local a,b=q[i+1],q[j+1]
        if (a>y)~=(b>y) and x<(q[j]-q[i])*(y-a)/(b-a)+q[i] then hit=not hit end
        j=i
      end
      return hit
    end)
  end
  local function line(c,x,y,b,d,w)
    w=w or .005
    local dx,dy=b-x,d-y
    local len=math.sqrt(dx*dx+dy*dy)
    if len<.0001 then return end
    local nx,ny=-dy*w/len,dx*w/len
    poly(c,x+nx,y+ny,b+nx,d+ny,b-nx,d-ny,x-nx,y-ny)
  end
  return {p=p,r=rect,e=ell,g=poly,l=line}
end
local function base(d,sky)
  d.r(1,0,0,1,1); d.r(2,0,.31,1,.29)
  d.g(3,0,.45,.11,.32,.20,.37,.33,.24,.54,.43,.69,.32,.79,.38,.91,.29,1,.39,1,.65,0,.65)
  d.g(4,0,.48,.13,.41,.23,.47,.41,.38,.58,.52,.78,.41,1,.46,1,.70,0,.70)
  d.r(9,0,.58,1,.42)
  if sky then d.r(2,0,.44,1,.035) end
end
local function tiled(d,from,to,y)
  local l,r,g=d.l,d.r,d.g
  g(8,from,y+.06,from+.06,y,to-.07,y-.025,to,y+.07,to,y+.105,from,y+.095)
  l(4,from,y+.073,to,y+.085,.013); l(3,from,y+.049,to-.008,y+.067,.008)
  for i=0,20 do
    local x=from+i*(to-from)/21
    l(7,x,y+.034,x-.023,y+.074,.0026)
  end
end
local function person(d,x,y,h,coat,t,pose)
  local actor=pose=="row" and figure or path.station
  actor(d,x,y,h,coat,coat==19 and 18 or 15,coat==23 and 24 or 16,t,pose)
end
local function stroll(d,t,a,b,coat,seconds,offset,action)
  return path.actor(d,t,a,b,coat,coat==19 and 18 or 15,coat==23 and 24 or 16,seconds,offset,action)
end
local function ground(d,top,lo)
  d.g(10,0,top,1,top-.025,1,1,0,1)
  for i=1,7 do
    local y=top+i*i*.006
    d.l(12,0,y,1,y-.014,.003)
  end
  for i=-3,6 do d.l(lo or 11,.49+i*.026,top,.5+i*.21,1,.003) end
end
local function lamp(d,x,y,s,t)
  x=x+(t and sin(t*.7+y)*.005 or 0)
  d.l(8,x,y-s*.8,x,y-s*.27,.003)
  d.e(15,x,y,s*.46,s*.58); d.e(13,x,y,s*.39,s*.48)
  d.e(14,x-.06*s,y,s*.18,s*.43)
  d.l(15,x,y+s*.50,x,y+s*.72,.003)
end
local function spring_lamp(d,x,y,s,t,fine)
  x=spring_detail.lamp_x(x,y,t)
  local l,r,e=d.l,d.r,d.e
  l(8,x,y-s*.80,x,y-s*.43,.0025)
  e(15,x,y,s*.46,s*.49)
  e(13,x-.025*s,y-s*.015,s*.415,s*.444)
  e(14,x-.08*s,y-s*.025,s*.275,s*.377)
  e(17,x-.125*s,y-s*.045,s*.100,s*.307)
  for _,rib in ipairs({-.34,-.19,.19,.34}) do
    for k=0,5 do
      local a,b=k/6,(k+1)/6
      l(rib<0 and 14 or 15,x+rib*s*(.46+.54*sin(a*math.pi)),y+s*(a*.82-.42),
        x+rib*s*(.46+.54*sin(b*math.pi)),y+s*(b*.82-.42),.0018)
    end
  end
  r(15,x-s*.21,y-s*.49,s*.42,s*.086)
  r(21,x-s*.16,y-s*.473,s*.32,s*.039)
  r(15,x-s*.18,y+s*.417,s*.36,s*.10)
  r(21,x-s*.14,y+s*.445,s*.28,s*.042)
  l(14,x,y+s*.50,x,y+s*(fine and .56 or .84),.0027)
end

-- The gateway uses lintel, inset panels and a narrow light seam rather
-- than painting the whole opening bright. Side walls follow the perspective.
local function spring_gateway(d,v)
  local r,e,g,l=d.r,d.e,d.g,d.l
  for _,side in ipairs({-1,1}) do
    local function x(u) return side<0 and u or 1-u end
    g(5,x(0),.243,x(.35),.316,x(.35),.702,x(0),.811)
    g(4,x(0),.729,x(.35),.651,x(.35),.702,x(0),.811)
    g(6,x(0),.246,x(.35),.316,x(.35),.327,x(0),.269)
    for j=0,6 do
      local a,b=.337+j*.057,.351+j*.042
      l(j%3==1 and 22 or 16,x(0),a,x(.35),b,.0017)
      if j<6 then
        for k=0,3 do
          local u=(k+(j%2==0 and .48 or .98))*.081
          local yy=a+(b-a)*u/.35
          l(22,x(u),yy,x(u),yy+.057-.015*u/.35,.0017)
        end
      end
    end
    l(10,x(0),.733,x(.35),.654,.003)
  end
  r(22,.316,.214,.362,.479); tiled(d,.20,.81,.14)
  r(8,.337,.226,.329,.462)
  r(12,.344,.253,.315,.414)
  -- Door leaves and trim.
  for i,x in ipairs({.366,.510}) do
    r(15,x,.277,.124,.374)
    r(20,x+.005,.281,.109,.359)
    r(7,x+.011,.292,.101,.338)
    for j,y in ipairs({.306,.474}) do
      r(15,x+.012,y,.097,.141)
      r(8,x+.017,y+.008,.086,.121)
      r(7,x+.023,y+.013,.074,.110)
      l(20,x+.023,y+.013,x+.096,y+.013,.0028)
      for k=0,3 do
        local u=x+.031+k*.017
        l(15,u,y+.025,u+.002*(k%2),y+.109,.0016)
      end
    end
    if i==1 then r(8,.492,.277,.016,.372) end
    local handle=x+(i==1 and .099 or .026)
    e(8,handle,.460,.013,.025);e(21,handle,.447,.008,.014)
    e(11,handle,.469,.009,.020);e(8,handle,.469,.005,.011)
    r(11,x+.014,.632,.092,.006)
  end
  local night=v.cue=="vigil" or v.cue=="midnight"
  r(night and 14 or 12,.498,.289,night and .005 or .003,.353)
  r(18,.344,.651,.317,.021);r(12,.335,.672,.336,.031)
  r(11,.328,.704,.351,.008);r(4,.323,.712,.361,.013)
end

local function spring(d,v,L,t,fine)
  base(d); ground(d,.67)
  local r,e,g,l=d.r,d.e,d.g,d.l
  if v.cue=="midnight" and not fine and not v.ambient then
    -- Distant fireworks stay behind the roof. Near ground sparks are drawn last.
    for j,f in ipairs({{.17,.161,.12},{.83,.115,.135},{.468,.055,.067}}) do
      local phase=(j*.31+(t or .3)*.29)%1
      local x,y,spread=f[1],f[2],f[3]*(.44+.57*phase)
      local ink=j%2==0 and 24 or 17
      for i=1,15 do
        local a=i*math.pi*2/15+j*.23
        local dx,dy=cos(a)*spread,sin(a)*spread*.92
        l(ink,x+dx*.36,y+dy*.36,x+dx*.75,y+dy*.78,.0031)
        e(i%3==0 and 17 or ink,x+dx,y+dy+.006,.0042,.0065)
      end
    end
  end
  spring_gateway(d,v)
  if v.near>.53 then
    for _,x in ipairs({.350,.622}) do
      r(15,x,.29,.025,.327);r(13,x+.005,.30,.014,.307)
      for i=0,4 do r(14,x+.009,.323+i*.054,.006,.024) end
    end
    r(13,.405,.244,.188,.031)
    for i=0,3 do r(14,.421+i*.047,.25,.020,.009) end
    for _,a in ipairs(spring_detail.lamps) do spring_lamp(d,a[1],a[2],a[3],v.ambient or t,fine) end
  end
  for _,x in ipairs({.16,.82}) do
    r(22,x-.054,.712,.111,.126);e(11,x,.714,.052,.032)
    e(23,x,.672,.060,.052);e(13,x+.020,.655,.029,.032)
  end
  if v.stage=="festival" then stroll(d,t,{.476,.728,.181},{.415,.849,.245},23,5,.31,"lantern") end
  if v.near>.66 then
    local end_x=v.cue=="midnight" and .716 or .749
    stroll(d,t,{.607,.787,.213},{end_x,.951,.356},19,7,.1,"greet")
  end
  if v.stage=="setup" then
    path.station(d,.343,.791,.325,20,15,13,t,"hang")
  else
    stroll(d,t,{.355,.799,.231},{.24,.962,.367},20,7,.62)
  end
  -- Closest edges of the plant beds overlap the paving and anyone behind them.
  for i=1,cycle.spring_planters(v) do
    local px=i==1 and .077 or .929
    e(8,px,.924,.069,.025)
    g(22,px-.048,.852,px+.047,.852,px+.033,.928,px-.029,.928)
    e(8,px,.854,.05,.020)
    e(23,px,.801,.063,.059)
    e(13,px+.018,.779,.020,.028)
  end
  if v.cue=="vigil" or v.cue=="midnight" then
    for i=1,12 do
      local xx=.702+(i%3)*.014; local y=.72+.011*i
      l(13,xx,y,xx+.012,y-.009,.0055)
    end
    if v.cue=="midnight" then
      local phase=(v.ambient or t or .2)*2.4
      for i=1,14 do
        local x=.728+sin(i*2.49+phase)*(.016+i*.0025)
        local y=.865-((i*.037+phase*.09)%.145)
        l(i%3==0 and 24 or 17,x,y,x+.012*sin(i),y-.012,.0028)
      end
    end
  end
end
local function qing(d,v,L,t)
  base(d);ground(d,.64,24)
  local r,e,g,l=d.r,d.e,d.g,d.l
  g(5,0,.22,.34,.27,.40,.67,0,.72)
  for i=1,8 do l(6,0,.25+i*.049,.348,.30+i*.037,.003) end
  tiled(d,0,.52,.15);r(8,.12,.235,.036,.492);r(7,.15,.245,.009,.474)
  g(3,.72,.41,1,.30,1,.70,.72,.60);tiled(d,.69,1,.349)
  l(22,.96,.75,.86,.28,.023);l(22,.89,.51,.70,.36,.008)
  for i=1,6 do e(13,.72+i*.047,.362+sin(i*2)*.028,.05,.036) end
  for i=1,13 do
    local a=(i*.381)%1
    e(12,a,.71+i%3*.082,.048,.013);l(24,a-.025,.712+i%3*.082,a+.02,.707+i%3*.082,.002)
  end
  if v.stage=="festival" then stroll(d,t,{.60,.683,.133},{.71,.732,.177},23,7,.55) end
  local hand,fy,h,dir,turn=stroll(d,t,{.59,.766,.207},{.43,.931,.295},19,8,v.stage=="depart" and .68 or .25,"umbrella")
  local ux,uy=hand+(turn or dir)*h*.206,fy-h*1.055
  local a=h/.23
  local px,py=ux,uy
  d.props.umbrella={x=ux,y=uy,h=h}
  -- The canopy shares position and apparent size with its carrier.
  local function gx(c,...)
    local pts={...}
    for i=1,#pts,2 do pts[i],pts[i+1]=px+(pts[i]-ux)*a,py+(pts[i+1]-uy)*a end
    g(c,unpack(pts))
  end
  gx(8,ux-.128,uy+.032,ux-.080,uy-.038,ux-.025,uy-.075,ux+.038,uy-.074,ux+.097,uy-.037,ux+.123,uy+.032)
  gx(13,ux-.114,uy+.010,ux-.062,uy-.050,ux+.012,uy-.075,ux+.077,uy-.042,ux+.108,uy+.014)
  for i=-2,2 do
    l(8,ux,uy-.072*a,ux+i*.047*a,uy+(.012-abs(i)*.012)*a,.0017)
    e(24,ux+i*.048*a,uy+(.021-abs(i)*.011)*a,.004,.006)
  end
  l(11,ux,uy-.071*a,ux,uy+.124*a,.0038)
  for i=1,6 do
    local x=.025+i*.051
    r(8,x,.606,.029,.012); r(6,x+.003,.609,.023,.005)
  end
  if v.stage~="depart" and not v.ambient then
    for i=1,38 do
      local x=(i*.6182)%1; local y=d.drop_time and arrival.fall(i,d.drop_time) or (i*.371+(t or .4)*.13)%1
      if y>=0 and y<1 and (x>.35 or y>.36) and not (abs(x-ux)<.135*a and y>uy-.10*a and y<uy+.04*a)
      then l(i%3==0 and 24 or 13,x,y,d.drop_time and x or x-.013,y+.043,.0019) end
    end
  end
end
local function dragon(d,v,L,t)
  base(d,true); local r,e,g,l=d.r,d.e,d.g,d.l
  g(5,0,.48,.23,.50,.48,.52,.68,.49,1,.48,1,.59,0,.64)
  r(9,0,.59,1,.41)
  local wave=v.ambient or v.actor_time or t
  for i=1,33 do
    local x=(i*.618)%1;local y=.59+(i*.073)% .40
    local w=.028+(y-.57)*.21
    local step=(wave and sin(wave*(.64+.017*i)+i)*.016 or 0)
    l(i%3==0 and 24 or 12,x+step,y,x+w+step,y-.009,.0037)
  end
  g(8,0,.70,.21,.78,.37,1,0,1);g(22,0,.718,.20,.797,.345,1,0,1)
  for i=1,8 do l(11,0,.746+i*.035,.20+i*.016,.815+i*.035,.004) end
  local off=(v.stage=="depart" and -.13 or v.stage=="setup" and -.08 or 0)+path.track(t,{-.060,0,0},{.020,0,0},7,.26)
  if v.actor_time then
    local u=math.min(v.actor_time/3.7,1)
    off=off-.94*(1-u)^2+u*(.052*sin(wave*.67)+.009*sin(wave*4))
  end
  d.props.boat=off
  local function x(a)return off+a end
  g(8,x(.245),.683,x(.78),.692,x(.91),.642,x(.798),.810,x(.352),.807)
  g(13,x(.278),.699,x(.77),.71,x(.875),.681,x(.782),.785,x(.354),.782)
  l(14,x(.32),.72,x(.80),.731,.010)
  for i=0,16 do
    local u=x(.36+i*.025)
    l(15,u,.745,u+.013,.773,.0028)
    l(14,u+.013,.773,u+.025,.745,.0028)
  end
  for i=1,5 do
    local px=x(.37+i*.066)
    person(d,px,.731,.136,i%2==0 and 20 or 19,wave,"row")
    local f=sin((wave or 0)*4+px*8)
    local hand=px+(.43+f*.19)*.136*.59
    local blade=px+.077+f*.053
    local dy=arrival.feet(d.drop_time,.731)-.731
    l(22,hand,.657+dy,blade,.833+dy,.004)
    l(14,blade-.012,.817+dy,blade+.008,.853+dy,.008)
  end
  g(15,x(.792),.742,x(.821),.632,x(.84),.554,x(.900),.562,x(.913),.607,x(.962),.602,x(.956),.648,x(.895),.658,x(.881),.724)
  g(14,x(.827),.687,x(.854),.584,x(.893),.590,x(.916),.623,x(.947),.617,x(.930),.643,x(.883),.641,x(.857),.69)
  e(18,x(.888),.610,.012,.021);e(17,x(.884),.603,.004,.007)
  l(15,x(.906),.638,x(.956),.625,.003)
  e(18,x(.939),.624,.005,.006)
  l(11,x(.949),.632,x(.979),.649,.002)
  l(13,x(.850),.575,x(.808),.529,.007);l(13,x(.875),.574,x(.894),.522,.007)
  for i=1,8 do
    local u=x(.38+i*.065); l(24,u,.821+sin(i)*.017,u+.024,.818+sin(i)*.016,.003)
  end
  stroll(d,t,{.067,.819,.162},{.227,.962,.288},20,7,.38,"flag")
end
local function timber_window(d,a,b,y,z,outside)
  local r,l=d.r,d.l
  r(22,a,y,b-a,z-y);r(1,a+.028,y+.039,b-a-.056,z-y-.073)
  r(2,a+.028,y+(z-y)*.65,b-a-.056,(z-y)*.35-.034)
  if outside then outside() end
  for i=1,4 do
    local xx=a+i*(b-a)/5; r(7,xx,y,.009,z-y)
  end
  for i=1,2 do
    local yy=y+(z-y)*i/3
    l(7,a,yy,b,yy,.010)
    l(16,a+.025,yy-.008,b-.025,yy-.008,.0022)
  end
  l(16,a+.018,z-.021,b-.018,z-.021,.0045)
end
local function table_top(d,x,y,w)
  d.g(7,x,y,x+w,y-.035,x+w+.042,y+.120,x-.05,y+.147)
  d.g(10,x+.012,y+.005,x+w-.015,y-.025,x+w+.029,y+.096,x-.037,y+.122)
  d.l(8,x-.042,y+.143,x-.049,y+.265,.009)
  d.l(8,x+w+.035,y+.114,x+w+.041,y+.223,.009)
end
local function qixi(d,v,L,t)
  local r,e,g,l=d.r,d.e,d.g,d.l
  r(5,0,0,1,1);g(7,0,.11,.26,.19,.24,1,0,1);g(6,.69,.22,1,.12,1,1,.76,1)
  timber_window(d,.23,.77,.032,.654)
  if L.daylight<.44 then
    for i=1,13 do
      local x=.266+(i*.263)% .45;local y=.078+(i*.173)% .293
      if (x-.23)%.108>.016 and abs(y-.24)>.018 then e(i%5==0 and 17 or 11,x,y,.0044,.0065) end
    end
  end
  r(8,0,.65,1,.35);r(10,0,.76,1,.24);table_top(d,.28,.713,.45)
  g(13,.376,.746,.566,.712,.620,.822,.34,.853)
  for i=1,12 do l(i%2==0 and 14 or 24,.36,.768,.599,.727+i*.007,.0026) end
  e(15,.554,.761,.061,.024);e(11,.553,.753,.055,.021)
  e(13,.553,.753,.040,.013)
  for i=1,6 do
    local a=i*math.pi/3
    e(24,.553+cos(a)*.018,.752+sin(a)*.008,.004,.0045)
  end
  if not v.actor_time then l(17,.46,.77,.62+sin((t or 0)*1.4)*.025,.66,.003) end
  e(14,.644,.697,.043,.032); e(8,.64,.695,.021,.013);l(15,.642,.688,.641,.648,.003)
  g(22,.645,.682,.615,.463,.72,.431,.705,.692)
  l(24,.631,.511,.714,.495,.003);l(24,.634,.569,.712,.558,.003);l(24,.642,.620,.704,.615,.003)
  person(d,.297,.903,.323,23,t,"sew")
  if v.stage=="festival" then stroll(d,t,{.735,.799,.225},{.891,.962,.314},19,6,.41,"lantern") end
  -- The near apron hides the knees of the person at the embroidery table.
  g(8,.302,.835,.758,.808,.752,.850,.29,.873)
  l(16,.295,.845,.751,.822,.003)
end
local function mid(d,v,L,t)
  base(d);ground(d,.67)
  local r,e,g,l=d.r,d.e,d.g,d.l
  if L.daylight<.52 then e(11,.653,.188,.061,.084);e(24,.654,.185,.052,.074) end
  g(5,0,.48,.28,.46,.40,.62,0,.72);tiled(d,0,.42,.36)
  g(6,.75,.50,1,.44,1,.77,.72,.69);tiled(d,.70,1,.365)
  l(22,0,.031,.32,.22,.015);l(22,.119,.103,.28,.048,.009);l(22,.214,.152,.372,.106,.006)
  for i=1,17 do
    local x=(i*.263)% .38; local y=.024+(i*.173)% .23
    e(i%3==0 and 14 or 23,x,y,.033,.022)
  end
  if v.near>.55 then
    table_top(d,.33,.698,.35);e(17,.5,.748,.098,.046);e(11,.50,.742,.083,.036)
    for i=1,3 do
      local x=.45+(.048*i);e(15,x,.742,.022,.019);e(14,x,.736,.021,.015)
      for j=0,5 do
        local a=j*math.pi/3
        e(16,x+.012*cos(a),.737+.008*sin(a),.0032,.004)
      end
      e(17,x,.737,.004,.004)
    end
    for _,x in ipairs({.370,.636}) do e(17,x,.792,.033,.021);e(13,x,.789,.022,.012) end
  end
  if v.near>.55 then
    person(d,.287,.843,.293,20,t,"serve")
    g(8,.279,.844,.72,.817,.711,.86,.269,.885)
    l(16,.278,.855,.710,.832,.004)
  else stroll(d,t,{.19,.82,.209},{.24,.962,.312},20,6,.51) end
  if v.stage=="festival" then
    stroll(d,t,{.795,.778,.176},{.914,.901,.248},19,7,.44,"lantern")
    stroll(d,t,{.674,.941,.161},{.79,.963,.187},23,6,.48)
  end
end
local function ninth(d,v,L,t)
  base(d);local r,e,g,l=d.r,d.e,d.g,d.l
  g(5,0,.48,.11,.39,.31,.44,.54,.31,.82,.36,1,.29,1,1,0,1)
  g(7,0,.54,.19,.48,.37,.54,.61,.42,.85,.54,1,.41,1,1,0,1)
  g(10,.29,1,.455,.54,.618,.49,.51,.66,.768,1)
  for i=0,8 do
    local y=.562+i*i*.0061
    l(12,.45-(y-.56)*.33,y,.54+(y-.56)*.52,y-.017,.0038)
  end
  tiled(d,.47,.97,.20)
  for _,x in ipairs({.52,.69,.91}) do r(22,x,.297,.026,.299);r(8,x,.299,.007,.298) end
  l(8,.497,.53,.945,.513,.010); l(22,.50,.496,.948,.476,.008)
  for _,x in ipairs({.52,.69,.91}) do
    r(8,x-.012,.301,.050,.021);r(16,x-.007,.296,.040,.009)
    l(15,x+.007,.331,x+.007,.470,.0024)
  end
  for i=1,8 do r(7,.52+i*.047,.488,.005,.05) end
  l(22,0,.78,.41,.57,.016);l(8,0,.844,.41,.617,.010)
  for i=0,5 do l(22,.067*i,.79-i*.033,.067*i,.99-i*.063,.005) end
  for i=1,18 do
    local x=.08+(i*.263)% .19;local y=.75+(i*.173)% .19
    if i>10 then x=x+.65;y=y-.03 end
    local bob=.008*sin((v.ambient or t or 0)+i)
    l(23,x,y+.051,x+bob,y,.004); e(13,x+bob,y,.022,.024)
    for j=0,5 do
      local a=j*math.pi/3
      e(14,x+bob+cos(a)*.012,y+sin(a)*.014,.005,.006)
    end
    e(16,x+bob,y,.006,.008)
  end
  if v.stage~="approach" then stroll(d,t,{.493,.624,.098},{.524,.766,.168},19,7,.53) end
  stroll(d,t,{.516,.743,.154},{.459,.978,.321},20,9,.4,"cane")
  -- Flowers at the camera edge are larger than flowers along the trail.
  l(23,.123,1,.145,.907,.008);e(13,.148,.907,.033,.041)
  e(14,.135,.898,.017,.023);e(16,.151,.905,.009,.014)
end
local function winter(d,v,L,t)
  local r,e,g,l=d.r,d.e,d.g,d.l
  r(7,0,0,1,1);g(5,.22,.19,1,.12,1,.83,.21,.82)
  timber_window(d,.39,.99,.015,.60,function()
    sky.outside(d,v,v.snow_time or t or .4,36,.426,.063,.537,.483)
  end)
  -- Keep the skirting above the table apron so the legs read against the floor.
  r(7,0,.741,1,.034);r(10,0,.775,1,.225)
  g(22,.065,.553,.275,.539,.299,.770,.056,.788)
  g(16,.065,.553,.275,.539,.299,.739,.056,.757)
  r(8,.089,.568,.176,.164);e(7,.177,.563,.096,.033);e(8,.177,.551,.084,.032)
  r(22,.113,.611,.129,.071);r(8,.136,.623,.083,.047)
  l(16,.117,.699,.236,.699,.004)
  for i=1,4 do r(15,.138+i*.014,.638,.009,.022+(i%2)*.009) end
  e(13,.177,.541,.055,.022)
  if L.daylight<.8 then e(14,.177,.537,.03,.018) end
  -- At a 2:1 viewport the table is about one standing figure wide.
  -- Keep the cook and dish to the right of the dashboard shortcuts.
  e(7,.70,.933,.125,.018)
  l(8,.607,.750,.602,.938,.008);l(8,.784,.741,.789,.930,.008)
  l(16,.612,.778,.608,.917,.003);l(16,.779,.772,.783,.91,.003)
  l(7,.609,.861,.786,.85,.009)
  g(7,.617,.680,.771,.668,.801,.745,.589,.757)
  g(16,.621,.687,.766,.676,.790,.733,.599,.745)
  g(8,.589,.754,.801,.742,.801,.780,.589,.791)
  l(16,.591,.758,.798,.747,.004)
  -- Porcelain rim and foot, with room for chopsticks beside the dish.
  e(7,.676,.734,.038,.010)
  e(11,.676,.723,.033,.014)
  e(17,.676,.712,.035,.015)
  e(16,.676,.709,.028,.009)
  for i=0,2 do e(17,.659+i*.017,.707,.007,.009) end
  if v.stage~="depart" and not v.ambient then
    for i=1,2 do
      local x=.650+i*.017;local p=t or .5
      l(24,x,.692,x+.007*sin(i+p),.653,.002)
      l(24,x+.007*sin(i+p),.653,x+.004,.615,.002)
    end
  end
  l(8,.720,.733,.741,.687,.003);l(8,.731,.733,.752,.687,.003)
  -- Keep the walkers in front of the stove fire and the serving hand
  -- in front of the steam, including while either figure enters.
  local people=painter()
  people.actor_time,people.seed,people.drop_time=d.actor_time,d.seed,d.drop_time
  people.figure_width=.45
  person(people,.874,.915,.463,20,t,"ladle")
  stroll(people,t,{.307,.898,.324},{.134,.961,.380},19,7,.57)
  d.people=people.p
end
local draw={spring_festival=spring,qingming=qing,dragon_boat=dragon,qixi=qixi,mid_autumn=mid,double_ninth=ninth,winter_solstice=winter}
function M.sample(view,light,t,fine)
  local d=painter()
  d.drop_time=view.drop_time
  d.actor_time,d.seed=view.actor_time,view.actor_seed
  d.props={}
  draw[view.id](d,view,light,t,fine)
  local zoom=cycle.zoom(view)
  return function(x,y,with_layer)
    local u=clamp(.5+(x-.5)/zoom)
    local v=clamp(.54+(y-.54)/zoom)
    local at=floor(v*(Y-1)+.5)*X+floor(u*(X-1)+.5)
    local person=d.people and d.people[at]
    if person and with_layer then return person,true end
    return person or d.p[at] or 1
  end,d.props
end
return M
