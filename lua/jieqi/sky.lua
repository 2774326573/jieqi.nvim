-- Open-Meteo conditions -> a compact visual description. Positive wind is east.
local M={}
local air=require("jieqi.wind")
local noise,drift=air.noise,air.drift
local sin,floor=math.sin,math.floor
local intensity={
  [51]=.23,[53]=.33,[55]=.48,[56]=.28,[57]=.48,
  [61]=.55,[63]=.92,[65]=1.55,[66]=.52,[67]=1.35,
  [71]=.50,[73]=.92,[75]=1.55,[77]=.35,[80]=.53,[81]=1,[82]=1.7,
  [85]=.64,[86]=1.5,[95]=1.18,[96]=1.34,[97]=1.7,[99]=1.8,
}
function M.profile(d)
  if not d or not d.code then return {kind="waiting",title="四时山色"} end
  local c=d.code
  local wind=0
  if d.speed and d.direction then
    wind=-sin(math.rad(d.direction))*math.min(d.speed/32,1)
  end
  local s={wind=wind,amount=intensity[c],cover=d.cover}
  if c==0 then s.kind,s.title="clear","晴空如洗"
  elseif c<=3 then
    s.kind,s.title="cloud",c==3 and "层云低垂" or "流云过山"
    s.cover=c==3 and 1 or math.min(.82,math.max(.16,s.cover or (c==1 and .22 or .58)))
  elseif c==45 or c==48 then s.kind,s.title="fog","雾漫山间"
  elseif (c>=71 and c<=77) or c==85 or c==86 then s.kind,s.title="snow","雪花纷纷"
  elseif c>=95 then s.kind,s.title="storm","雷雨过境"
  else s.kind,s.title="rain",c<=57 and "细雨如丝" or "山中听雨" end
  return s
end

-- Stretch raindrops along the wind vector. Each drop changes lanes off screen.
function M.rain(s,t,count,put)
  local slope=s.wind*.31+.043*drift(t/3.3,16)+.019*drift(t/1.3,361)
  for i=1,floor(count*s.amount) do
    local depth=(i*.754877666)%1
    local speed=.28+depth*.37+s.amount*.06
    local age=t*speed+(i*.618033989)%1
    local y=(age%1)*1.12-.06
    local seed=i*81.19+floor(age)*7.97
    local x=noise(seed)*1.4-.2+(y-.5)*slope
    local birth=t-age%1/speed
    if x>=0 and x<1 and y>=0 and y<1 and noise(seed+3)>.16+.15*drift(birth/5.4,82) then
      put(x,y,depth,slope)
    end
  end
end

-- Layered banks of cloud or valley mist. Compute the outlines once per column.
function M.landscape(s,t,w,h,pal,light,back,mix)
  if s.kind=="clear" or s.kind=="waiting" then return back end
  local fog=s.kind=="fog"
  local cover=s.kind=="cloud" and s.cover or 1
  local storm=s.kind=="storm"
  local haze=mix("#374960",storm and "#697C94" or "#B8C6CE",light.daylight)
  for i=1,7 do
    pal[i]=mix(pal[i],haze,fog and .78 or (i<=4 and .48 or .19)*cover)
  end
  pal[13],pal[14]=mix(pal[2],haze,.50),mix(pal[3],"#D3E2EB",.10+light.daylight*.24)
  pal[19],pal[20]=mix(pal[1],"#24364F",.32),mix(pal[2],"#233349",.16)
  pal[21]=mix(pal[4],"#DFE9EE",fog and .27 or .16)
  local wind=s.wind
  local speed=(wind<0 and -1 or 1)*(.009+.035*math.abs(wind))
  local gust=.016*drift(t/6.8,7)+.008*drift(t/3.8,870)
  local shape=drift(t/8.2,904)
  local bank,edge,low={},{},{}
  for x=0,w-1 do
    local a=x/w-t*speed+gust
    local b=x/w-t*speed*.57+gust*.52
    bank[x]=h*(.10+.075*sin(9*a)+.027*sin(24*a+shape)+.011*sin(51*a-shape))
    edge[x]=h*(.14+.051*sin(12*b+2)+.03*sin(27*b-shape)+.013*sin(55*b+shape))
    low[x]=h*(.48+.044*sin(10*b)+.015*sin(26*a+shape))
  end
  return function(x,y)
    local base=back(x,y)
    if fog then
      if y<.72*h and (math.abs(y-low[x])<.043*h or math.abs(y-bank[x]-.49*h)<.023*h) then return 21 end
      if y<.41*h and (base==9 or base==16) then return 3 end
    elseif y<.43*h then
      if cover>=.9 then
        if y<bank[x] then return 19 end
        if y<edge[x]+.095*h then return 20 end
        if y<edge[x]+.136*h then return 13 end
        if base==9 or base==16 then return 4 end
      else
        local thickness=bank[x]-(.19-.12*cover)*h
        if thickness>0 and y<.23*h and y>.23*h-thickness then
          return y<.23*h-thickness*.42 and 14 or 13
        end
        if edge[x]>(.23-.07*cover)*h and y>.29*h and y<edge[x]+.13*h then return 21 end
      end
    end
    return base
  end
end

-- Confine precipitation to the outdoor part of a holiday illustration.
function M.outside(d,v,t,count,x,y,w,h)
  local s=v.sky
  if not s or s.kind=="snow" then
    require("jieqi.snow").each(t,floor(count*(s and s.amount or 1)),function(u,r,depth)
      d.e(depth==1 and 2 or 24,x+u*w,y+r*h,.002+depth*.0016,.002+depth*.002)
    end,s and s.wind)
  elseif s.kind=="rain" or s.kind=="storm" then
    M.rain(s,t,count,function(u,r,depth,slope)
      local len=.025+.038*depth
      if r>len and u>.03 and u<.97 then
        d.l(depth>.65 and 24 or 2,x+u*w,y+r*h,x+(u-len*slope)*w,y+(r-len)*h,.003)
      end
    end)
  elseif s.kind=="cloud" or s.kind=="fog" then
    for i=1,6 do
      local u=(i*.617+t*((s.wind<0 and -.009 or .009)+s.wind*.035)+.045*drift(t/5.1,i))%1.4-.2
      if u>.12 and u<.88 then
        d.e(2,x+w*u,y+h*(.10+.06*(i%3)),.11*w,.037*h)
      end
    end
  end
end
return M
