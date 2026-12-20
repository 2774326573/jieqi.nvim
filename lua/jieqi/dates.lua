local M, rows = {}, require("jieqi.data")
M.first_year, M.last_year = 2025, 2036
local festival_names = {
  spring_festival="春节", lantern_festival="元宵节", qingming="清明节", dragon_boat="端午节",
  qixi="七夕节", mid_autumn="中秋节", double_ninth="重阳节", winter_solstice="冬至",
}
M.holidays = {
  ["01-01"] = { id = "new_year", name = "元旦", label = "元旦 · 钟楼跨年" },
  ["02-14"] = { id = "valentines", name = "情人节", label = "情人节 · 河岸灯桥" },
  ["05-01"] = { id = "labor_day", name = "劳动节", label = "劳动节 · 晴日林荫" },
  ["10-31"] = { id = "halloween", name = "万圣节", label = "万圣节 · 秋夜南瓜巷" },
  ["12-25"] = { id = "christmas", name = "圣诞节", label = "圣诞节 · 雪夜松灯" },
}
local function leap(y) return y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0) end
local days = { 31,28,31,30,31,30,31,31,30,31,30,31 }
local function length(y,m) return m == 2 and leap(y) and 29 or days[m] end
function M.parse(iso)
  if type(iso) ~= "string" then return nil end
  local ys,ms,ds = iso:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
  local y,m,d = tonumber(ys),tonumber(ms),tonumber(ds)
  if y and y >= 1 and m >= 1 and m <= 12 and d >= 1 and d <= length(y,m) then return y,m,d end
end
function M.today(zone, now)
  now = now or os.time()
  if zone == "china" then return os.date("!%Y-%m-%d", now + 28800) end
  return os.date("%Y-%m-%d", now)
end
function M.next_day(iso)
  local y,m,d = M.parse(iso)
  if not y then return nil end
  d = d + 1
  if d > length(y,m) then
    d,m = 1,m+1
    if m > 12 then m,y = 1,y+1 end
  end
  return ("%04d-%02d-%02d"):format(y,m,d)
end
local function doy(y,m,d)
  for i=1,m-1 do d = d+length(y,i) end
  return d
end
-- Count calendar days in the dashboard's date, independent of DST or city time.
function M.next_festival(iso, include_international)
  local y,m,d = M.parse(iso)
  if not y then return end
  local today = doy(y,m,d)
  for year=y,y+1 do
    local first, names
    local function consider(md,name)
      if year==y and md<iso:sub(6) then return end
      if not first or md<first then first,names=md,name
      elseif md==first then names=names.."、"..name end
    end
    local row=rows[year]
    if row and row.festivals then
      for id,md in pairs(row.festivals) do consider(md,festival_names[id]) end
    end
    if include_international then
      for md,holiday in pairs(M.holidays) do consider(md,holiday.name) end
    end
    if first then
      local month,day=tonumber(first:sub(1,2)),tonumber(first:sub(4,5))
      return names,doy(year,month,day)-today,month,day
    end
    today=today-doy(year,12,31)
  end
end
function M.festival(iso)
  local y = M.parse(iso)
  if not y or not rows[y] or not rows[y].festivals then return nil end
  local md = iso:sub(6)
  for name, date in pairs(rows[y].festivals) do if md == date then return name end end
end
function M.lunar_year(iso)
  local year=M.parse(iso)
  local row=rows[year]
  if not row or not row.festivals then return nil end
  return iso:sub(6)<row.festivals.spring_festival and year-1 or year
end
function M.lunar(iso)
  local y,m,d = M.parse(iso)
  if not y or y < M.first_year or y > M.last_year then return nil end
  local md, start, month = iso:sub(6)
  for _, entry in ipairs(rows[y].months) do
    if entry[1] > md then break end
    start,month = entry[1],entry[2]
  end
  local today = doy(y,m,d)
  if not start then
    local prev = rows[y-1].months
    start,month = prev[#prev][1],prev[#prev][2]
    today = today + (leap(y-1) and 366 or 365)
    y = y-1
  end
  local ln = tonumber(month:match("^%d+"))
  return ("%02d-%02d"):format(ln, today - doy(y,tonumber(start:sub(1,2)),tonumber(start:sub(4,5))) + 1), month:sub(-3) == "bis"
end
function M.events(iso, events)
  if not M.parse(iso) then return {} end
  local out, lunar, is_leap = {}, M.lunar(iso)
  for _, event in ipairs(events or {}) do
    if (event.lunar and event.lunar == lunar and (not is_leap or event.include_leap == true))
      or (event.date and event.date == iso:sub(6)) or (event.on and event.on == iso) then
      out[#out+1] = event
    end
  end
  return out
end
return M
