-- Short, bounded arrivals shared by the dashboard, character layers and reminders.
local M = {}
function M.progress(t, duration)
  local u = math.min(1, math.max(0, t / duration))
  return u * u * (3 - 2 * u)
end

function M.feet(t, ground)
  if not t then return ground end
  return (ground + .03) * M.progress(t, 1.65) - .03
end

function M.duration(id)
  if id == "double_ninth" or id == "qingming" then return 5.5 end
  return 1.8
end

-- Each festival leaf or raindrop has one birth time and one pass. Its column never changes.
function M.fall(i, t)
  local delay = ((i-1)*.61803399 % 1) * 1.35
  local flight = 2.75 + (i*.41421356 % 1) * 1.1
  return (t - delay) / flight
end

-- A red hat, bright scarf and dark outline stay legible on snow and trees.
local sprite = {
  "......WW.....",
  "....DRRRD....",
  "...DRRRRRD...",
  "..DGGGGGGGD..",
  "..DDDDDDDDD..",
  "..DDSSSSSDD..",
  "..DDSDSDSDD..",
  "..DSSSSSSSD..",
  "...DSSSSSD...",
  "GGRRGGGGGG...",
  "..DRRRGRRRD..",
  ".DRDRRWRRDRD.",
  ".DSDRRGRRDSD.",
  "...DDDDDDD...",
  "...DBB.DBB...",
  "..DDDD.DDDD..",
}
function M.mascot(t,w,h,put,seed)
  if w<46 or h<32 then return end
  local scale=(w>=174 and h>=96) and 2 or 1
  local size=#sprite*scale/h
  local ground=(h-3)/h
  local home={math.max(.09,7*scale/w),ground,size}
  local path=require("jieqi.scene_path")
  local x,y,_,dir,step=path.walk(t,seed,{.46,ground-2/h,size},home,.43)
  local cx,base=math.floor(w*x+.5),math.floor(y*h+.5)
  local function dot(px,py,ink)
    if px>=0 and px<w and py>=0 and py<h then put(px,py,ink) end
  end
  for dx=-4*scale,4*scale do dot(cx+dx,base,10) end
  local swing=step.swing
  local blink=(t+(seed or 0))%4.3<.14
  for row,line in ipairs(sprite) do
    for col=1,#line do
      local ink=line:sub(col,col)
      if blink and row==7 and (col==6 or col==8) then ink="S" end
      if ink~="." then
        local side=col<7 and -1 or 1
        local a,b=(col-7)*dir,row-#sprite-1
        if row>=15 then
          local foot=step.feet[side*dir<0 and 1 or 2]
          a=a+math.floor((foot.x-x)*w/scale-side*dir+.5)
          b=b-math.floor(foot.lift*h/scale+.5)
        elseif row>=11 and row<=13 and (col<=3 or col>=11) then
          a=a+math.floor(side*dir*swing+.5)
          if step.wave and side>0 then b=b-math.floor(step.wave*(2.2+1.1*math.sin(t*5))) end
        elseif row==10 and col<5 then
          b=b+math.floor(math.sin(t*6+col*.5)+.5)
        elseif row<10 and math.abs(swing)>.74 then b=b-1 end
        for dy=0,scale-1 do for dx=0,scale-1 do
          dot(cx+a*scale+dx,base+b*scale+dy,ink)
        end end
      end
    end
  end
end
return M
