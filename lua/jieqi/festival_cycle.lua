-- Festival dates follow the configured cultural calendar, independently of lighting.
local dates,data=require("jieqi.dates"),require("jieqi.data")
local M={}
-- Bounded scenes must fill the viewport even at the farthest camera
-- position. Sampling beyond the plate repeats the first/last actor pixel.
function M.zoom(view)
  if view.international then return 1 end
  if view.id=="lantern_festival" then return .69+.31*view.near end
  return 1+.03*view.near
end
M.ids={"spring_festival","lantern_festival","qingming","dragon_boat","qixi","mid_autumn","double_ninth","winter_solstice"}
M.titles={
  spring_festival={"巷口备年","贴联备席","收席送客"},
  lantern_festival={"灯市将开","结彩备灯","灯市余韵"},
  qingming={"雨入长巷","檐下备伞","雨歇归途"},
  dragon_boat={"沿堤寻鼓","河边整舟","收桨回岸"},
  qixi={"晚巷向庭","临窗设案","撤案收线"},
  mid_autumn={"桂香入巷","庭中设席","桂影散席"},
  double_ninth={"循径上山","亭边摆菊","沿阶下山"},
  winter_solstice={"雪巷见灯","灶边备碗","炉边余温"},
}
local function fraction(clock)
  if type(clock)~="string" then return 0 end
  local h,m=clock:match("^(%d%d):(%d%d)$")
  if not h then return 0 end
  return math.max(0,math.min(1439,tonumber(h)*60+tonumber(m)))/1440
end
function M.year_end(year)
  return {id="zodiac",stage=tostring(year),year=year,near=1}
end
-- A mascot takes the place of the foreground planter on its side.
function M.spring_planters(view)
  if not view.spring_year then return 2 end
  return view.stage=="setup" and 0 or 1
end
function M.view(iso,clock,festival)
  local y=dates.parse(iso)
  if not y then return nil end
  if iso:sub(6)=="12-30" or iso:sub(6)=="12-31" then return M.year_end(y) end
  local t=fraction(clock)
  local candidates={}
  local nxt=dates.next_day(iso)
  local nxt2=dates.next_day(nxt)
  for _,year in ipairs({y-1,y,y+1}) do
    local row=data[year]
    for _,id in ipairs(M.ids) do
      local md=row and row.festivals and row.festivals[id]
      if md and (not festival or festival==id) then
        local target=("%04d-%s"):format(year,md)
        local stage,near
        if iso==target then stage,near="festival",1
        elseif nxt==target then stage,near="setup",.43+.57*t
        elseif nxt2==target then stage,near="approach",.43*t
        elseif dates.next_day(target)==iso then stage,near="depart",1-t end
        if stage then
          local cue,spring_year
          if id=="spring_festival" then
            if stage=="setup" or stage=="festival" then spring_year=year end
            if stage=="setup" and t>=1425/1440 then cue="vigil"
            elseif stage=="festival" and t<20/1440 then cue="midnight" end
          end
          candidates[#candidates+1]={id=id,stage=stage,near=near,day=t,cue=cue,spring_year=spring_year}
        end
      end
    end
  end
  -- The actual date wins; impending celebrations beat yesterday's aftermath.
  local rank={festival=4,setup=3,approach=2,depart=1}
  local best
  for _,item in ipairs(candidates) do
    if not best or rank[item.stage]>rank[best.stage] then best=item end
  end
  return best
end
function M.title(view)
  if view.spring_year and view.stage=="setup" then
    return (view.cue=="vigil" and "除夕守岁" or "除夕").." · 迎"..require("jieqi.calendar").year_label(view.spring_year)
  end
  if view.id=="zodiac" then return "春节迎"..require("jieqi.calendar").year_label(view.year+1) end
  local slot=({approach=1,setup=2,depart=3})[view.stage]
  return slot and M.titles[view.id][slot]
end
return M
