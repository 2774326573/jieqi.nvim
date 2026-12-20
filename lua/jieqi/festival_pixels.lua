-- Holiday accents use the terminal's half-cell pixels. Keep the actor clock
-- separate from wind and fireworks, and never draw over dashboard text.
local M={}
local wind=require("jieqi.wind")
local cycle=require("jieqi.festival_cycle")
local noise,drift=wind.noise,wind.drift
local mix=require("jieqi.lantern_street").mix
local sin,cos,abs,floor=math.sin,math.cos,math.abs,math.floor
local tau=math.pi*2
local colors={
  k="19162D",b="373660",v="725397",u="8FA6DE",i="C7E4FF",w="FFF9DD",
  r="AF2641",R="F14A43",o="FF8E41",g="FFC451",y="FFE596",m="793641",
  p="FF9CB2",P="EE597D",l="D0A9EA",a="72D5D6",A="CBF8E7",t="247E81",
  f="184955",j="438258",s="85B653",S="CEDD77",n="6C4533",d="B57944",
  e="EAA765",c="ADC9C3",h="869BB3",q="607998",B="35568B",z="F4C1A0"
}
local themes={
  spring_festival="131535 2F2854 92505A 492E4B 6B3343 874743 5D1D35 28162D 48324C 694454 BE7852 33263F F43E37 FF9639 AA193B CC6133 FFE699 161729 357197 CE3041 FFC48E 854344 9B5773 FF8E56",
  dragon_boat="4DABD2 CBE9DE 72A8A4 3C8886 2C7771 9DCAAC 194D5B 1F4152 167D89 66D6D1 B8EBD0 2CA6A5 EC4137 FFD557 AF2134 E58837 FFF0A1 192841 266698 C72E3E F7BC7F 81412A 448557 ACF6DC",
  qixi="19163F 594585 7769A8 292140 563453 74465B 362344 1D1532 5D496C 533756 EBB8C0 694A65 E45586 FCB66E 883B6A B96654 FFE0AB 16142E 4F689B BF5E9E F6B086 A66C52 7F75B6 F9CCEC",
  mid_autumn="121D42 785683 4F5280 252C54 40415E 524263 283450 181D39 323451 494364 BB8666 292743 F26947 FBC957 B76830 BC6946 FFE6A8 18172F 327296 B7434C FEC48C 613B3B 587251 FBE6A2",
  winter_solstice="233761 6883AB 486690 343353 905043 AF6646 593445 2F2033 937484 A05740 EDA669 563648 ED5934 FF9D42 AD382E AA5F35 FFE5AF 1C192C 356286 B52F3C F9BA89 7A4434 726684 D3EAFE",
  lantern_festival="141532 433464 4C3659 221B37 6A3245 86414B 713642 291B30 39304C 4D3C58 8C5654 30283F F44937 FFA041 9A2035 A45745 FFE39B 19182E 47799C D43C43 FFC28E 934A42 8551A0 C46B45",
}
local horizons={spring_festival="913957",lantern_festival="A54461",qingming="DAE6CD",
  dragon_boat="DAF3DA",qixi="895EA2",mid_autumn="D8867A",double_ninth="FFCF85",
  new_year="6664A8",halloween="AB516C",valentines="EE8BA1",labor_day="FFEAB7",christmas="617EBC"}
local function palette(v,L,pal)
  local id=v.id
  local theme=themes[id]
  if theme then
    local n=24
    local strength=id=="dragon_boat" and L.daylight or (1-L.daylight*.73)
    for hex in theme:gmatch("%x+") do
      n=n+1
      pal[n]=mix(pal[n],"#"..hex,strength)
    end
  else
    pal[45]=mix(pal[45],"#FFC18D",.74)
    pal[44]=mix(pal[44],"#D24A42",.68)
    pal[43]=mix(pal[43],"#42729B",.58)
    if L.dark then pal[25]=mix(pal[25],"#121435",.72) end
  end
  if id=="double_ninth" and not L.dark then
    pal[25],pal[27],pal[29],pal[31]="#7BAABF","#E4A95E","#BE7135","#813F34"
  end
  if id=="qingming" then pal[37]="#409E88";pal[43]="#266273" end
  if id=="christmas" then pal[47]="#206357" end
  local ink={}
  for _,key in ipairs({"k","b","v","u","i","w","r","R","o","g","y","m","p","P","l",
    "a","A","t","f","j","s","S","n","d","e","c","h","q","B","z"}) do
    pal[#pal+1]="#"..colors[key]
    ink[key]=#pal
  end
  local top=pal[25]
  local bottom=horizons[id] and "#"..horizons[id] or pal[26]
  if L.daylight>.4 and id~="double_ninth" and id~="dragon_boat" and id~="qingming" then
    bottom=mix(bottom,pal[26],.82)
  elseif L.dark and (id=="dragon_boat" or id=="qingming" or id=="labor_day") then
    bottom=pal[26]
  end
  for i=0,8 do
    pal[#pal+1]=mix(top,bottom,(i/8)^1.4)
    ink[i]=#pal
  end
  return ink
end

-- Normalized design grid at 168 columns by 49 rows. Snap sprites as units
-- to keep fine lines from shimmering between neighbouring terminal cells.
local function brushes(view,ink,w,h)
  local sky,front={},{}
  local zoom=cycle.zoom(view)
  local sx,sy=w*zoom/168,h*zoom/98
  local dx,dy=w*(1-zoom)*.5,h*(1-zoom)*.54
  local function put(x,y,c,behind)
    local xx,yy=floor(x*sx+dx+.5),floor(y*sy+dy+.5)
    if xx<0 or xx>=w or yy<0 or yy>=h then return end
    local layer=behind and sky or front
    layer[yy*w+xx]=ink[c]
  end
  local function line(x,y,a,b,c,behind)
    local n=math.max(1,math.ceil(math.max(abs(a-x)*sx,abs(b-y)*sy)))
    for i=0,n do put(x+(a-x)*i/n,y+(b-y)*i/n,c,behind) end
  end
  local function stamp(x,y,art,behind)
    local scale=math.max(1,floor(math.min(sx,sy)+.35))
    local left=floor(x*sx+dx-#art[1]*scale/2+.5)
    local top=floor(y*sy+dy-#art*scale/2+.5)
    local layer=behind and sky or front
    for r,row in ipairs(art) do
      for j=1,#row do
        local role=ink[row:sub(j,j)]
        if role then
          for i=0,scale-1 do for k=0,scale-1 do
            local a,b=left+(j-1)*scale+i,top+(r-1)*scale+k
            if a>=0 and a<w and b>=0 and b<h then layer[b*w+a]=role end
          end end
        end
      end
    end
  end
  return {p=put,l=line,s=stamp,sky=sky,front=front,small=math.min(sx,sy)<.73}
end

local function spark(d,x,y,c,behind)
  d.p(x,y,"w",behind)
  d.p(x-1,y,c,behind);d.p(x+1,y,c,behind)
  d.p(x,y-1,c,behind);d.p(x,y+1,c,behind)
end
local function stars(d,t,n)
  for i=1,n do
    local x,y=noise(i+31)*168,noise(i+361)*39
    local glow=sin(t*(.74+noise(i)*1.64)+i*2.9)
    if glow>.96 and i%5==0 then spark(d,x,y,"u",true)
    elseif glow>-.63 then d.p(x,y,glow>.67 and "i" or "q",true) end
  end
end

local function fireworks(d,t,newyear,count)
  for j=1,count or 4 do
    local age=t/(2.25+.94*noise(j+3))+j*.623
    local k=floor(age)*7+j
    local p=age%1
    local cx=(j%2==0 and 123 or 11)+noise(k+72)*34
    local cy=6+noise(k+65)*(newyear and 18 or 9)
    local color=({"g","P","a","o","p","l"})[1+floor(noise(k+8)*6)]
    if p<.17 then
      local y=cy+24*(1-p/.17)^2
      d.l(cx,y,cx,y+3,color,true);d.p(cx,y,"w",true)
    elseif p<.88 then
      local a=(p-.17)/.71
      local radius=(9+noise(k+26)*12)*(1-(1-a)^3)
      if a<.19 then spark(d,cx,cy,"y",true) end
      for i=1,22 do
        local seed=k*123+i
        local theta=tau*i/22+noise(k)*tau
        local r=radius*(.55+noise(seed)*.49)
        if a<.49+.50*noise(seed+44) then
          for tail=0,2 do
            local q=r*(1-.12*tail)
            local x=cx+cos(theta)*q+.8*a
            local y=cy+sin(theta)*q*.83+a*a*11-tail*a
            d.p(x,y,tail==0 and a<.4 and "w" or tail==2 and "v" or color,true)
          end
        end
      end
    end
  end
end
local lantern={
  "....ngggn....","..mrrgggrrm..",".rRooRRRooRr.","rRoRgogoRoRRr",
  "rRooygggyooRr","rRooywywyooRr","rRooygggyooRr",".rRooRRRooRr.",
  "..mrrrrrrrm..","....ngggn....",
}
local function lamp(d,t,x,y,i)
  local sway=drift(t/2.6,71*i)*1.8
  local u=x+sway
  d.l(x,(i==11 or i==17) and 33 or 0,u,y-4,"m")
  d.s(u,y,d.small and {".ngggn.","rRoooRr","RoywyoR","RoywyoR","rRoooRr",".ngggn."} or lantern)
  d.l(u,y+5,u+sway,y+10,"r")
  d.p(u,y+6,"y")
  for k=-1,1 do d.l(u+sway,y+9,u+sway*1.3+k,y+13-abs(k),k==0 and "g" or "R") end
end
local function petals(d,t,autumn)
  for i=1,25 do
    local age=t/(6+noise(i)*8)+i*.381
    local seed=i*37+floor(age)*117
    local p=age%1
    local x=noise(seed)*182-14+16*p+4*sin(p*11+i)+5*drift(t/4,76)
    local y=p*108-5+2*sin(17*p+i)
    local c=autumn and (i%3==0 and "R" or "o") or (i%2==0 and "g" or "y")
    d.p(x,y,c)
    if i%3==0 then d.p(x+cos(i+p*24),y+1,autumn and "d" or "e") end
  end
end
local function birds(d,t,dark)
  for j=1,4 do
    local x=((t*(4+j*.53)+noise(81+j)*191)%193)-9
    local y=9+noise(51+j)*14+2*sin(t*.81+j*4)
    local a=sin(t*(4+j*.32)+j)>0
    if dark then
      d.s(x,y,a and {"k.......k","kk.k.k.kk",".kkkkkkk.","..k.k.k.."} or
        {"...k.k...","..kkkkk..",".kk.k.kk.","k.......k"})
    else
      d.p(x,y,"f");d.p(x-1,y-(a and 1 or 0),"f");d.p(x+1,y-(a and 1 or 0),"f")
    end
  end
end
local draw={}

function draw.spring_festival(d,t,v,L)
  if v.cue=="vigil" then fireworks(d,t,false,2)
  elseif v.cue=="midnight" then fireworks(d,t,false) end
  if v.near<.55 then return end
  -- Gilded door studs, red-paper rosettes and strings of firecrackers.
  -- Upturned roof corners and warm highlights on each glazed tile.
  for j=0,18 do
    local x=35+j*5.4
    local y=13+math.min(3,math.min(j,18-j))
    d.l(x,y,x+2,y+1,"m")
    d.p(x,y,"e")
  end
  for j=0,1 do
    local x,dir=j==0 and 35 or 133,j==0 and -1 or 1
    d.l(x,14,x+dir*5,10,"k");d.l(x,15,x+dir*5,11,"m")
    d.p(x+dir*5,10,"g")
  end
  for _,x in ipairs({73,94}) do
    d.s(x,42,{"...g...","..gRg..",".gRRRg.","gRygyRg",".gRRRg.","..gRg..","...g..."})
    for j=0,2 do d.p(x-5+j*5,32,"e");d.p(x-5+j*5,54,"e") end
    d.s(x,50,{".ggg.","gmnmg",".gyg."})
  end
  for j,x in ipairs({7,159}) do
    local u=x+1.5*drift(t/3.2,j*53)
    d.l(x,0,u,23,"g")
    for i=0,8 do
      local a=u+(i%2==0 and -2 or 2)
      local y=21+i*3
      d.l(u,y,a,y+2,"r");d.l(u,y-1,a,y+1,"R");d.p(a,y+2,"y")
    end
  end
  for j=1,cycle.spring_planters(v) do
    local x=j==1 and 13 or 155
    local sway=drift(t/2.2,131*j)
    d.l(x,76,x+sway,64,"n")
    for i=1,35 do
      local y=64+noise(i*11+j)*17
      local u=x+(noise(i*7+j)-.5)*(21-abs(73-y)) + sway
      if i%4==0 then
        d.s(u,y,{".g.","ooo",".r."})
      else
        d.l(u-1,y+1,u+1,y,i%3==0 and "j" or "f")
        d.p(u,y-1,"s")
      end
    end
    d.l(x-7,85,x+7,85,"R");d.l(x-5,89,x+5,89,"g")
    d.s(x,87,{".g.","gRg",".g."})
  end
  for i=1,21 do
    local age=t/(4+noise(i)*6)+i*.28
    local x=(i%2==0 and 128 or 9)+noise(i+floor(age)*31)*31+sin(t+i)*1.6
    d.p(x,80-age%1*60,i%3==0 and "g" or "o")
  end
end
function draw.lantern_festival(d,t,v,L)
  if v.stage~="depart" then
    for i=1,17 do
      local age=t/(10+noise(i)*17)+i*.71
      local p=age%1
      local x=24+noise(floor(age)*19+i)*120+3*sin(t*.53+i)
      local y=45-51*p
      if i%4==0 then d.s(x,y,{".oo.","oyyo","oyyo",".gg.",".rr."},true)
      else d.p(x,y,"g",true);d.p(x,y+1,"o",true) end
    end
  end
  if v.near>.62 then
    lamp(d,t,12,45,11);lamp(d,t,155,43,17)
    for _,x in ipairs({14,154}) do
      d.l(x-12,71,x+12,71,"k")
      d.l(x-12,72,x+12,72,"e")
      for i=-2,2 do
        local u=x+i*4.8
        d.l(u,70,u,62+abs(i),"d")
        for a=1,3 do
          d.p(u,69-a*2+abs(i),"R");d.p(u+1,69-a*2+abs(i),"o")
        end
      end
      d.l(x-9,73,x-9,86,"m");d.l(x+9,73,x+9,86,"m")
      d.s(x,78,{"nnnnnnnnnnn","ngggggggggn","ngRygRgyRgn","ngggggggggn","nnnnnnnnnnn"})
    end
    for i=1,20 do
      local x=(i%2==0 and 32 or 134)+noise(i)*14-7
      local y=68+noise(i+100)*27
      if sin(t*1.4+i)>.21 then d.l(x,y,x+noise(i)*5,y,i%4==0 and "g" or "d") end
    end
  end
end
function draw.qingming(d,t,v)
  -- Willow fronds in front of the eaves, raindrops caught by the oil-paper umbrella.
  for i=1,20 do
    local x=168-i*3.2
    local top=12-i*.78+2*sin(i)
    local len=10+noise(i+7)*19
    local last=x
    for j=0,len do
      local u=x+(j/len)^1.4*(sin(i*.6+t*1.1)*2+3*drift(t/3,19)-3)
      d.l(last,top+j-1,u,top+j,"j")
      if j%3==0 then d.l(u,top+j,u-1.4,top+j+2,i%3==0 and "s" or "t") end
      last=u
    end
  end
  if v.stage=="depart" then return end
  local canopy=v.props and v.props.umbrella or {x=.43,y=.62,h=.295}
  local cx,cy=canopy.x*168,canopy.y*98
  local radius=canopy.h*88
  for i=1,113 do
    local age=t/(1.55+noise(i)*1.27)+i*.322
    local y=age%1*105-4
    local x=noise(i*47+floor(age))*180-2-y*.105+1.7*drift(t/2,41)
    if not (abs(x-cx)<radius and y>cy-radius*.38 and y<cy+canopy.h*101) then
      d.l(x,y,x-.5,y+1+i%3,i%4==0 and "A" or "c")
    end
  end
  for i=1,12 do
    local age=t/(1.6+noise(i))+i*.477
    local x=noise(41*i+floor(age))*168
    local y=70+noise(19*i+floor(age))*25
    local r=age%1*6
    if abs(x-cx)>radius and r<4.7 then
      d.p(x-r,y,"A");d.p(x+r,y,"A");d.l(x-r*.48,y+1,x+r*.48,y+1,"c")
    end
  end
end
function draw.dragon_boat(d,t,v)
  for i=1,6 do
    local x=(i*71+t*(1+noise(i)))%199-22
    local y=9+noise(i+9)*12
    d.l(x,y,x+15,y,"A");d.l(x+4,y-1,x+11,y-1,"A")
    d.l(x+7,y-2,x+9,y-2,"w")
  end
  birds(d,t)
  -- Race pennants, the dragon's whisker, and a wake at each paddle.
  for side=0,1 do
    local x=side==0 and 0 or 130
    for i=0,6 do
      local u=x+i*6
      local y=4+sin(i*.5)*3
      d.l(u,y,u+6,4+sin((i+1)*.5)*3,"n")
      for j=0,5 do
        local off=sin(t*2+i)*j*.36
        d.l(u+off+j*.48,y+j,u+off+5-j*.48,y+j,({"R","g","t"})[(i+side)%3+1])
      end
    end
  end
  local off=v.props and v.props.boat or -.060
  local head=168*(.888+off)
  d.s(head,59,{".rrggg.","rgyyyyg","gykkwyg",".gkkgy.","..ooo.."})
  d.l(head+8,62,head+14,65,"y");d.l(head+14,65,head+18,64+sin(t*3),"g")
  for i=1,5 do
    local x=off+.37+i*.066
    local wave=sin(t*4+x*8)
    if wave<.6 and (v.drop_time or 2)>1.6 then
      local blade=(x+.077+wave*.053)*168
      d.l(blade-3,83,blade+2,83,"A")
      for j=1,4 do
        local p=(t*1.66+j*.27)%1
        d.p(blade-6*p,82-13*p*(1-p)*noise(i+j),j%2==0 and "a" or "A")
      end
    end
  end
  for i=1,48 do
    local y=60+noise(i+23)*37
    local x=(noise(i+89)*187-t*(3+noise(i)*6))%190-10
    if (x>59 or y<70) and (y>84 or y<64 or x>152) then
      d.l(x,y,x+2+3*sin(i+t*.55),y,i%3==0 and "A" or "a")
    end
  end
end
function draw.qixi(d,t,v,L)
  -- Milky Way, two bright stars and a bridge of magpies behind the lattice.
  for i=1,148 do
    local x=45+noise(i+21)*78
    local y=13+.29*(x-45)+(noise(i+137)+noise(i+280)-1)*16
    if y>8 and sin(t*(.42+noise(i))+i)>-.38 then d.p(x,y,i%4==0 and "l" or "u",true) end
  end
  for i=1,12 do
    local x=56+i*4.4
    local y=37-sin(i*.235)*7+.64*sin(t*2+i)
    d.p(x,y,"k",true);d.p(x-1,y-1,"i",true);d.p(x+1,y-1,"i",true)
  end
  for j,xy in ipairs({{64,17},{104,30}}) do
    spark(d,xy[1],xy[2],"p",true)
    if sin(t*2+j)>.15 then d.p(xy[1],xy[2]-2,"w",true);d.p(xy[1],xy[2]+2,"w",true) end
  end
  for i=1,8 do
    local x=61+i*4
    d.p(x,75+sin(i*1.4)*1.8,i%2==0 and "g" or "p")
  end
  lamp(d,t,18,22,35);lamp(d,t,149,22,79)
end
local rabbit={
  "..k...k....",".kwk.kwk...",".kwpkwwk...",".kwpkwwk...","..kwwwk....",
  ".kwwwwwk...","kwwwkwwk...","kzwwpwwwkk.",".kwwwwwwwwk","..kwwwzwwww","..kwwzzwwwk",".kwwkkwwwk.",
}
function draw.mid_autumn(d,t,v,L)
  if L.daylight<.52 then
    for y=-14,14 do for x=-14,14 do
      local r=x*x+y*y
      if r<190 then
        local c=r>143 and "v" or r>120 and "e" or r>92 and "g" or "w"
        if r<101 and ((x+4)^2+(y+4)^2<10 or (x+6)^2+(y-1)^2<5 or
          (x-4)^2+(y-5)^2<13 or (x-6)^2+y*y<5) then c="y" end
        d.p(109+x,18+y,c)
      end
    end end
    for i=1,6 do
      local x=(t*(.65+noise(i))+i*37)%188-20
      local y=22+noise(i+8)*9
      d.l(x,y,x+19,y,"l");d.l(x+4,y-1,x+13,y-1,"v")
    end
  end
  petals(d,t,false)
  if v.near>.72 then
    d.s(95,d.small and 61 or 66,d.small and {"k.k..","wkww.","kwkw.","wzwwk",".wzww"} or rabbit)
    for j=1,3 do
      local x=76+8*j
      d.s(x,73,{".oooo.","ogyygo","oggggo",".dddd."})
    end
  end
  for i=1,15 do
    local x=noise(i+31)*57
    local y=noise(i+121)*14+4
    d.s(x,y,{".g.","gyg",".e."})
  end
end
function draw.double_ninth(d,t)
  birds(d,t);petals(d,t,true)
  for i=1,15 do
    local x=(i%2==0 and 2 or 122)+noise(i+4)*39+sin(t+i)*.65
    local y=76+noise(i+56)*19
    d.l(x,y,x-1,y+4,"j")
    d.s(x,y,i%2==0 and {".g.g.","gyyyg",".yoy.","gyyyg",".g.g."} or {".o.o.","ogwgo",".ogo."})
  end
end
local cat={"k.....k","knkkknk","ngggggn","gykgkyg","nggyggn",".nrrrn.","nngggng","nggyyng","nngyynn"}
function draw.winter_solstice(d,t,v)
  -- Warm stove coals and two wisps above the dish.
  for i=-7,7 do
    local x=30+i
    local n=1+(1-abs(i)/8)*(4+2*drift(t/.36,i*13)+2*sin(i*1.3+t*6))
    local k=x+1.4*drift(t/.49,329)
    d.l(x,54,k,54-n,"R");d.l(x,54,k,54-n*.73,"o")
    d.l(x,54,x,54-n*.38,"y")
  end
  d.l(21,55,39,55,"k")
  d.l(54,56,70,56,"n")
  if v.stage~="depart" then
    for i=1,2 do
      for j=0,6 do
        local p=(j/7+t*(.46+noise(i)*.19))%1
        local x=109+i*3+sin(t*1.9+p*8+i)*p*1.6+drift(t/3,i)*p
        if p<.83 then d.p(x,67-p*(8+i*2),p<.39 and "w" or "c") end
      end
    end
  end
  for i=0,2 do
    local x=111+i*3
    d.p(x,69,"w");d.p(x,68,"y")
  end
  d.s(58,d.small and 49 or 51,cat)
  local a=sin(t*1.85)*2
  d.l(61,54,65,53,"e");d.l(65,53,66+a,50,"g")
  lamp(d,t,15,15,16)
end

function draw.new_year(d,t)
  fireworks(d,t,true)
  for i=1,24 do
    local a=i*tau/24
    d.p(84+10*cos(a),36+10*sin(a),i%2==0 and "o" or "g")
  end
  d.l(84,36,84+6*sin(t*tau/60),36-6*cos(t*tau/60),"r")
  d.p(84,36,"g")
  for _,x in ipairs({5,162}) do
    for i=1,12 do
      local p=(t*(.24+noise(i)*.45)+i*.71)%1
      d.p(x+sin(i+x)*p*21,92-72*p*(1-p),p>.50 and "o" or "y")
    end
  end
end
function draw.valentines(d,t)
  for i=1,12 do
    local age=t/(7+noise(i)*7)+i*.612
    local x=12+noise(floor(age)*27+i)*138+sin(i+t*.84)*3
    local y=43-49*(age%1)
    d.s(x,y,i%3==0 and {".PP.PP.","PwpPppP","PpppppP",".PpppP.","..PpP..","...P..."} or
      {"p.p","PPP",".P."},true)
  end
  for i=1,21 do
    local x=42+noise(i+38)*84+sin(t+i)*3
    local y=63+noise(i+453)*7
    d.l(x,y,x+3+sin(t*1.8+i)*2,y,i%3==0 and "p" or "v")
  end
end
function draw.labor_day(d,t)
  birds(d,t)
  for i=1,34 do
    local x=(i%2==0 and 1 or 128)+noise(i)*37
    local y=73+noise(i+71)*23
    local a=drift(t/2.1,i+18)*1.5
    d.l(x,y,x+a,y-4,"j")
    d.p(x+a,y-4,i%2==0 and "w" or "g")
    d.p(x+a+1,y-5,i%2==0 and "w" or "o")
  end
  for j,x in ipairs({12,139}) do
    d.l(x,21,x,62,"n")
    d.p(x,20,"g")
    for i=0,16 do
      local y=22+sin(i*.47-t*3+j)*i*.12
      d.l(x+i,y,x+i,y+9,i%8<4 and "R" or "r")
      if i<8 then d.p(x+i,y+7,"g") end
    end
  end
end
function draw.halloween(d,t)
  birds(d,t,true)
  for i,x in ipairs({14,84,154}) do
    local y=i==2 and 71 or 88
    d.s(x,y,{"......jj.....","..rrrnjrrr...",".roooRoooor..","rogyRooRygor.",
      "roggoRogggoR.","rooRooRoooor.",".roggogogor..","..rrrrrrrr..."})
    if drift(t/.53,i*53)>.23 then d.p(x-3,y,"w");d.p(x+2,y,"w") end
  end
end
function draw.christmas(d,t)
  for j=1,6 do
    local n=j*3
    for i=0,n do
      local x=84+(i-n*.5)*2
      local y=22+j*7+2*sin(i/n*math.pi)
      if i<n then d.l(x,y,x+1,y,"j") end
      local glow=drift(t/.71,i*97+j*821)
      local color=({"R","g","a","P"})[(i+j)%4+1]
      if glow>.52 then spark(d,x,y,color)
      elseif glow>-.56 then d.p(x,y,color) end
    end
  end
  d.s(84,16,{"....y....","...gyg...","...gwg...","gyywwwyyg",".gywwwyg.","..gyyyg..","..gg.gg..",".g.....g."})
end
function M.frame(v,light,pal,w,h)
  local ink=palette(v,light,pal)
  local d=brushes(v,ink,w,h)
  local t=v.ambient or .42
  local id=v.id
  local outdoor=id~="winter_solstice" and id~="qixi"
  if light.dark and outdoor then stars(d,t,87) end
  if draw[id] and v.near>.28 then draw[id](d,t,v,light) end
  local gradient={}
  for y=0,h-1 do gradient[y]=ink[math.min(8,floor(y/h*19))] end
  return function(x,y,role)
    local at=y*w+x
    if d.front[at] then return d.front[at] end
    if role==1 or role==2 then
      if d.sky[at] then return d.sky[at] end
      if outdoor and y<h*.46 then return gradient[y] end
    end
  end
end
return M
