local M={}
local dates=require("jieqi.dates")
local stems={"甲","乙","丙","丁","戊","己","庚","辛","壬","癸"}
local branches={"子鼠","丑牛","寅虎","卯兔","辰龙","巳蛇","午马","未羊","申猴","酉鸡","戌狗","亥猪"}
function M.year_label(year)
  return stems[(year-4)%10+1]..branches[(year-4)%12+1].."年"
end
function M.date_label(iso)
  local year=dates.lunar_year(iso)
  return year and iso.." · "..M.year_label(year) or iso
end
local names={"正","二","三","四","五","六","七","八","九","十","冬","腊"}
local numbers={"一","二","三","四","五","六","七","八","九","十"}
local function weekday(y,m,d)
  -- Gregorian Sakamoto weekday, normalized to Monday=0.
  local offsets={0,3,2,5,0,3,5,1,4,6,2,4}
  if m<3 then y=y-1 end
  return (y+math.floor(y/4)-math.floor(y/100)+math.floor(y/400)+offsets[m]+d+6)%7
end
local function lunar_word(d)
  if d<11 then return "初"..numbers[d] end
  if d<20 then return "十"..numbers[d-10] end
  if d==20 then return "二十" end
  if d<30 then return "廿"..numbers[d-20] end
  return "三十"
end
function M.lunar_label(iso)
  local v,leap=dates.lunar(iso)
  if not v then return "农历 · 日期超出内置范围" end
  local m,d=tonumber(v:sub(1,2)),tonumber(v:sub(4,5))
  return "农历 · "..(leap and "闰" or "")..names[m].."月"..lunar_word(d)
end
function M.international_enabled()
  local g=vim.g.jieqi_international
  return g~=false and g~=0
end
function M.countdown(iso,limit)
  local name,days,month,day=dates.next_festival(iso,M.international_enabled())
  if not name or (limit and days>limit) then return nil end
  if days==0 then return "今天是"..name end
  return ("距%s还有 %d 天 · %d月%d日"):format(name,days,month,day)
end
function M.month(iso)
  local y,m,d=dates.parse(iso)
  if not y then return {} end
  local out={ ("%04d 年 %02d 月"):format(y,m), " 一  二  三  四  五  六  日 " }
  local cells={}
  for _=1,weekday(y,m,1) do cells[#cells+1]="    " end
  for day=1,31 do
    if not dates.parse(("%04d-%02d-%02d"):format(y,m,day)) then break end
    cells[#cells+1]=day==d and ("[%2d]"):format(day) or (" %2d "):format(day)
    if #cells==7 then out[#out+1]=table.concat(cells);cells={} end
  end
  if #cells>0 then
    while #cells<7 do cells[#cells+1]="    " end
    out[#out+1]=table.concat(cells)
  end
  return out
end
function M.week(iso)
  local y,m,d=dates.parse(iso)
  if not y then return {} end
  local offsets,dow={},weekday(y,m,d)
  for i=0,6 do
    local offset=i-dow
    local year,month,day=y,m,d+offset
    if day<1 then
      month=month-1
      if month<1 then month,year=12,year-1 end
      for n=31,28,-1 do
        if dates.parse(("%04d-%02d-%02d"):format(year,month,n)) then day=n+day;break end
      end
    elseif not dates.parse(("%04d-%02d-%02d"):format(year,month,day)) then
      month=month+1
      if month>12 then month,year=1,year+1 end
      while day>28 and not dates.parse(("%04d-%02d-%02d"):format(y,m,day)) do day=day-1 end
      day=d+offset-day
    end
    offsets[#offsets+1]=offset==0 and ("[%2d]"):format(day) or (" %2d "):format(day)
  end
  return {" 一  二  三  四  五  六  日 ",table.concat(offsets)}
end
return M
