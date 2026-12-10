-- City search: empty result retries with 市 suffix and big cities sort first.
local sys=vim.fn.tempname().."-state"
vim.fn.mkdir(sys,"p")
vim.env.XDG_STATE_HOME=sys
local w=require("jieqi.weather")
local count=0
local urls={}
vim.system=function(argv,_,callback)
  count=count+1
  local url=argv[#argv]
  urls[#urls+1]=url
  local data
  if url:find("geocoding%-api") then
    -- Only 厦门市 matches; plain 厦门 returns nothing.
    data=url:find("%E5%B8%82",1,true)
      and {results={
        {name="厦门",admin1="福建省",latitude=24.5,longitude=118.1,feature_code="PPL",population=100},
        {name="厦门市",admin1="福建省",latitude=24.479,longitude=118.081,feature_code="PPLA2",population=4617251},
      }} or {results={}}
  else
    data={utc_offset_seconds=8*3600,
      current={temperature_2m=20,weather_code=0,time="2026-12-10T21:00"},
      daily={time={"2026-12-10"},sunrise={"2026-12-10T06:40"},sunset={"2026-12-10T17:19"},
        temperature_2m_min={15},temperature_2m_max={24}}}
  end
  callback({code=0,stdout=vim.json.encode(data)})
end
local picked,label
vim.ui.select=function(items,opts,callback)
  picked=items[1]
  label=opts.format_item(items[1])
  callback(items[1])
end
w.choose("厦门")
assert(vim.wait(1000,function() return picked~=nil end),"search did not finish")
assert(count==3,"expected geocoding retry and one forecast request, got "..count)
assert(picked.name=="厦门市" and picked.feature_code=="PPLA2","big city should sort first")
assert(label=="厦门市 · 福建省","unexpected label: "..tostring(label))
local saved=vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("state").."/jieqi/weather.json"),""))
assert(saved.name=="厦门市" and saved.latitude==24.479 and saved.longitude==118.081,
  "wrong city saved: "..vim.json.encode(saved))
print("City fallback search and population ordering passed")
