-- Year-end lantern square. All coordinates in the character painter are
-- relative to the feet, and mirrored together when the animal faces left.
local M={}
local sin,cos,pi,floor,abs=math.sin,math.cos,math.pi,math.floor,math.abs
local function round(v) return floor(v+.5) end
local noise=require("jieqi.wind").noise
local colors={
  "141530","25204A","392B5C","5C396A","934661","D16859", -- evening sky
  "412B51","291E40","17172F","786087","A59BC2","E7DCF2", -- roofs, snow
  "8D1835","E23737","FF7952","F5AD39","FFE28A","FFF5CC", -- silk and light
  "331E30","7F4037","B9683F","E59147","F5BE84","FFDEAE", -- chestnut
  "F7E7D2","FFFFFF","FC8C90","CC6472","96B9C8","607396", -- fur
  "357C79","61CF99","B2EC99","C17555","4E2E40","D0A387",
}
local K,B,C,A,F,W,S=19,20,21,22,23,24,25
local white,pink,gold,light=26,27,16,17
local coats={
  {29,30}, {34,B}, {A,C}, {white,S}, {32,31}, {33,31},
  {C,B}, {S,36}, {34,B}, {white,S}, {F,C}, {pink,28},
}
local function animal(year,dir,cx,ground,scale,t,stamp)
  local id=(year-4)%12+1
  local fur,shade=unpack(coats[id])
  local phase=t+(dir<0 and .55 or 0)
  local wave=sin(phase*4.3)
  local arriving=math.max(0,1-t/1.4)
  local bow=math.max(0,sin(phase*1.55-.9))^5
  local hop=(id==4 or id==9) and 3 or 1
  local rise=round(hop*math.max(0,sin(phase*3.1))^4+arriving*abs(sin(t*10))*2)
  local step=round(sin(t*12)*math.min(1,arriving*4)*2)
  local ox,oy=0,-rise
  local function rect(x,y,w,h,c)
    x,y=round(x+ox),round(y+oy)
    if dir<0 then x=1-x-w end
    stamp(round(cx+x*scale),round(ground+y*scale),
      round(cx+(x+w)*scale)-1,round(ground+(y+h)*scale)-1,c)
  end
  local function dot(x,y,c) rect(x,y,1,1,c) end
  local function oval(x,y,rx,ry,c)
    for j=-ry,ry do
      local n=floor((rx+.4)*math.sqrt(1-(j/(ry+.35))^2))
      rect(x-n,y+j,n*2+1,1,c)
    end
  end
  local function ball(x,y,r,c)
    oval(x,y,r,r,K)
    oval(x,y,r-1,r-1,c)
  end
  -- Tail silhouettes and planted feet.
  if id==1 or id==9 or id==12 then
    local r=id==12 and 1.6 or 2.6
    for i=0,22 do
      local a=i*.24
      local x=-6-r-r*sin(a)
      local y=-6+r*cos(a)+wave*i/19
      dot(x,y,id==9 and B or pink)
    end
  elseif id==4 then ball(-6,-4,2,white)
  elseif id==7 or id==11 or id==3 or id==5 or id==10 then
    for i=0,8 do
      local x,y=-4-i*.83,-4-i*.66+wave*i/5
      oval(x,y,2,2,K)
      local color=id==7 and B or id==10 and (i<5 and 31 or 32) or (id==3 and i%4<2 and K or fur)
      rect(x-1,y-1,3,3,color)
    end
  end
  if id==6 then
    oval(-2,-2,9,3,K);oval(-2,-2,8,2,shade);rect(-6,-3,10,1,fur)
    for j=0,4 do ball(-6+j*2,-4,2,fur) end
  else
    for _,side in ipairs({-1,1}) do
      local x=side*3
      local y=-1-math.max(0,side*step)
      oval(x,y,3,1,K);rect(x-2,y-1,5,1,shade)
    end
  end
  oval(0,-6,6,5,K);oval(0,-6,5,4,fur)
  oval(1,-5,3,3,id==6 and light or W)
  if id==3 then rect(-5,-6,3,1,K);rect(-5,-4,2,1,K) end
  -- A loose scarf end, a gold bell and a little greeting gesture.
  rect(-9,-8+wave,5,2,13);rect(-8,-8+wave,1,2,gold)
  local lift=round(2*bow)
  for _,side in ipairs({-1,1}) do
    local paw=side*(4-lift)
    local y=-5-lift+(side>0 and round(wave) or 0)
    oval(paw,y,2,2,K)
    rect(paw-1,y-1,3,3,fur)
    if id==7 or id==2 or id==8 then rect(paw-1,y,3,2,B);dot(paw-1,y,C) end
  end
  rect(-5,-10,12,3,13);rect(-5,-10,11,2,14)
  rect(-4,-9,3,1,15);ball(1,-7,1,gold);dot(1,-7,light)

  -- Head follows the nod independently of the feet.
  ox,oy=round(bow*1.5),oy-15+round(bow*2+.38*sin(phase*3))
  for _,side in ipairs({-1,1}) do
    local x=side*5
    if id==4 or id==7 then
      local n=id==4 and 8 or 6
      local lean=side*(1+round(sin(phase*3+side)))
      for j=0,n do
        local a=x+lean*j/n
        local tip=j==n or (id==7 and j==n-1)
        rect(a-(tip and 1 or 2),-4-j,tip and 3 or 5,1,K)
        if j<n then
          if not tip then rect(a-1,-4-j,3,1,fur) end
          dot(a,-4-j,pink)
        end
      end
    elseif id==1 or id==9 then
      ball(x*1.3,-3,id==1 and 4 or 3,fur);oval(x*1.3,-3,2,2,id==1 and pink or F)
    elseif id==2 or id==5 then
      for j=0,4 do
        local a=x+side*math.min(2,j)
        rect(a-1,-4-j,3,1,K);dot(a,-4-j,light)
        if id==5 and j==3 then rect(a-side*2-1,-8,3,1,gold) end
      end
      oval(x*1.55,-1,3,2,K);oval(x*1.55,-1,2,1,fur)
    elseif id==3 then ball(x,-5,3,K);oval(x,-5,1,1,pink)
    elseif id==11 then
      oval(x*1.45,0,3,5,K);oval(x*1.45,0,2,4,B)
    elseif id==12 then
      for j=0,4 do rect(x-2,-4-j,5-j,1,K);rect(x-1,-4-j,math.max(1,3-j),1,28) end
    end
  end
  if id==10 then
    for i=-1,1 do ball(i*2,-6-((i+1)%2),2,14) end
    oval(1,5,2,2,14)
  end
  if id==7 or id==5 then
    for i=0,4 do ball(-6+math.abs(2-i),-3+i*1.8,3,id==7 and B or 31) end
  end
  oval(0,0,8,6,K);oval(0,0,7,5,shade);oval(0,-1,7,4,fur)
  oval(1,1,6,4,fur)
  if id==8 then
    for i=-2,2 do ball(i*3,-4+abs(i),3,white) end
    oval(0,-3,7,2,white)
    for _,side in ipairs({-1,1}) do
      local x=side*7
      ball(x,-1,3,C);oval(x,-1,2,2,gold)
      rect(x-1,-2,3,2,B);dot(x,-1,light);dot(x+side,0,B)
    end
    oval(1,1,5,4,F)
  elseif id==3 then
    rect(-3,-4,7,1,K);rect(-2,-2,5,1,K);rect(0,-5,1,5,K)
    for _,i in ipairs({-1,1}) do rect(i*6-1,0,3,1,K);dot(i*6,2,K) end
  elseif id==9 then
    oval(-2,0,3,3,W);oval(4,0,3,3,W);oval(1,2,5,3,W)
  elseif id==7 then
    oval(-2,-5,4,2,B);rect(-4,-5,3,3,B);rect(-2,-4,3,2,K);dot(-1,-5,C)
    rect(-4,-7,6,1,K);rect(-3,-8,3,1,B)
    rect(1,-4,2,4,F);rect(1,-2,1,5,W)
  elseif id==2 or id==11 then
    oval(-3,0,3,3,B);rect(0,-4,2,5,S)
  elseif id==5 then
    for i=-1,1 do rect(i*3,-5,2,2,33) end
    rect(-5,-2,4,1,gold);rect(3,-2,4,1,gold)
  elseif id==6 then
    rect(-3,-4,5,1,32);dot(-4,-3,white)
  end
  local blink=phase%3.7<.16 or bow>.94
  for _,x in ipairs({-2,4}) do
    -- Subpixel highlights can replace a whole eye on narrow terminals.
    if scale<1 then
      local px=round(cx+(dir*(ox+x+.5)+.5)*scale-.5)
      local py=round(ground+(oy+1)*scale-.5)
      stamp(px,py,px+(blink and scale>.55 and 1 or 0),py,K)
    elseif blink then rect(x-1,1,3,1,K)
    else rect(x,0,2,2,K);dot(x,0,white) end
    if id~=3 then rect(x+(x<0 and -2 or 1),2,2,1,pink) end
  end
  if id==10 then rect(0,2,4,1,gold);rect(1,3,2,1,A)
  elseif id==6 then
    rect(1,3,2,1,K);rect(2,4,1,2,14);dot(1,6,14);dot(3,6,14)
  elseif id==2 or id==7 or id==12 or id==5 then
    oval(2,4,4,2,K);oval(2,4,3,1,id==12 and 28 or W)
    dot(1,4,K);dot(4,4,K)
    if id==5 then
      for i=0,7 do dot(-2-i,4+sin(phase*3+i*.7),gold);dot(6+i,4+cos(phase*3+i*.7),gold) end
    end
  else
    oval(1,3,3,1,id==1 and white or S)
    rect(1,2,2,1,id==1 and 28 or K);dot(1,3,K);dot(2,4,K)
    if id==4 or id==1 then rect(1,4,2,2,white) end
  end
end

local function layer(w,h,pal)
  local offset=#pal
  for _,hex in ipairs(colors) do pal[#pal+1]="#"..hex end
  local p={}
  local function put(x,y,c)
    x,y=round(x),round(y)
    if x>=0 and y>=0 and x<w and y<h then p[y*w+x]=offset+c end
  end
  local function rect(x0,y0,x1,y1,c)
    for y=math.max(0,y0),math.min(h-1,y1) do
      for x=math.max(0,x0),math.min(w-1,x1) do p[y*w+x]=offset+c end
    end
  end
  return p,rect,put
end

-- Keep the doorway, pedestrians and sky of the Spring Festival scene.
-- The incoming animal stays in the same spot when the old year leaves.
function M.spring(view,time,w,h,pal)
  local p,rect=layer(w,h,pal)
  local scale=math.min(w/116,h/58)
  local ground=round(h*.934)
  local radius=round(8*scale)
  local first=view.stage=="setup" and view.spring_year-1 or view.spring_year
  for year=first,view.spring_year do
    local dir=year==view.spring_year and -1 or 1
    local x=round((w-1)*(.5-dir*.37))
    rect(x-radius,ground,x+radius,ground+1,8)
    animal(year,dir,x,ground,scale,time or 3.4,rect)
  end
  return p
end

function M.frame(year,time,ambient,w,h,pal)
  local p,rect,put=layer(w,h,pal)
  local function disc(x,y,r,c)
    for j=-r,r do
      local half=floor(math.sqrt(r*r-j*j))
      rect(x-half,y+j,x+half,y+j,c)
    end
  end
  local t=time or 3.4
  local air=ambient or 3.4
  -- Layers of indigo sky, gold sparks and a crescent moon.
  for y=0,h-1 do rect(0,y,w-1,y,math.min(6,1+floor(y*8/h))) end
  for i=1,floor(w*h/82) do
    put(noise(i+90)*w,noise(i)*h*.55,sin(air*2+i)>.7 and light or 10)
  end
  local r=math.max(2,round(h*.065))
  local mx,my=round(w*.69),round(h*.13)
  disc(mx,my,r,light);disc(mx+round(r*.45),my-1,r-1,2)
  for i,x in ipairs({.23,.81,.36}) do
    local u=(air*.40+i*.39)%1
    local y=h*(i==3 and .16 or .24)
    if u<.24 then
      put(w*x,y+h*(.24-u)*1.45,18)
    elseif u<.90 then
      local a=(u-.24)/.66
      for j=1,16 do
        local angle=pi*j/8
        local radius=math.min(w*.134,h*.195)*(1-(1-a)^3)*(j%2==0 and 1 or .73)
        local c=({15,17,27})[i]
        for k=0,2 do
          local dist=radius*(1-k*.09)
          if a<.70 or (i+k+j)%3==0 then
            put(w*x+dist*cos(angle),y+dist*sin(angle)+a*a*h*.105,k==0 and 18 or c)
          end
        end
      end
    end
  end
  -- Distant rooflines and warm windows.
  for x=0,w-1 do
    local ridge=round(h*(.54+.054*sin(x*14/w)+.025*cos(x*32/w)))
    rect(x,ridge,x,h-1,7)
    local span=math.max(9,round(w/7))
    local edge=abs((x%span)/span-.5)*2
    local roof=round(h*(.62+.035*sin(floor(x/span)*3.7)+.070*edge-.050*edge^6))
    rect(x,roof,x,h-1,8)
    put(x,roof,11)
    if x%span>1 and x%span<span-2 and x%4<2 then
      local y=round(h*.704)
      rect(x,y,x,y+1,noise(floor(x/4))>.35 and 16 or 20)
    end
  end
  local floor_y=round(h*.78)
  rect(0,floor_y,w-1,h-1,10)
  rect(0,floor_y,w-1,floor_y,12)
  for i=1,3 do
    local y=floor_y+round(i*i*h*.018)
    rect(0,y,w-1,y,11)
    local size=8+i*5
    for x=i%2*6,w-1,size do rect(x,y,x,y+round(h*.025),11) end
  end
  -- Hanging lanterns sway independently above the two characters.
  local size=math.max(1,round(math.min(h*.044,w*.028)))
  for _,side in ipairs({-1,1}) do
    local x=round(w*(.5+side*.435)+sin(air*1.6+side)*size*.52)
    local y=round(.148*h+side*.019*h)
    rect(x,0,x,y+size*2,16)
    disc(x,y,size+1,13);disc(x,y,size,14)
    rect(x-1,y-size+1,x,y+size-1,15)
    put(x,y,17);rect(x-size+1,y+size,x+size-1,y+size,16)
    rect(x-size+1,y-size,x+size-1,y-size,16)
    put(x+sin(air*2),y+size*2+1,14)
  end
  local scale=math.min(w/82,h/34)
  local ground=round(h*.905)
  for i=0,1 do
    local dir=i==0 and 1 or -1
    local x=round((w-1)*(.5-dir*.294)-dir*w*.105*math.max(0,1-t/1.4)^2)
    local rx=round(8*scale)
    rect(x-rx,ground,x+rx,ground+1,8)
    rect(x-rx+2,ground+2,x+rx-2,ground+2,10)
    animal(year+i,dir,x,ground,scale,t,rect)
  end
  return p
end
return M
