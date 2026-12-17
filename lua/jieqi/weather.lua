-- Network is opt-in: only configured city coordinates go to Open-Meteo.
local M={}
local state=require("jieqi.state")
local S={}
local function valid_coord(x,limit)
  return type(x)=="number" and x==x and x>=-limit and x<=limit
end
local function clean(s)
  if type(s)~="string" then return "" end
  return vim.fn.strcharpart(vim.trim((s:gsub("[%c]"," "))),0,36)
end
local function validate(obj)
  return type(obj)=="table" and clean(obj.name)~="" and valid_coord(obj.latitude,90) and valid_coord(obj.longitude,180)
end
local function get_config()
  if S.config_loaded then return S.config end
  S.config_loaded=true
  local obj=state.read("weather")
  if validate(obj) then S.config=obj end
  return S.config
end
function M.location()
  local cfg=get_config()
  return cfg and clean(cfg.name) or nil, cfg and cfg.enabled~=false or false
end
function M.toggle(redraw)
  local cfg=get_config()
  if not cfg then return nil,"先选择天气城市" end
  local next_cfg=vim.deepcopy(cfg)
  next_cfg.enabled=cfg.enabled==false
  local ok,err=state.write("weather",next_cfg)
  if not ok then return nil,err end
  S={config=next_cfg,config_loaded=true}
  if next_cfg.enabled then M.refresh(redraw,true) end
  if redraw then redraw() end
  return true
end
local descriptions={[0]="晴",[1]="大致晴朗",[2]="多云",[3]="阴",[45]="雾",[48]="冻雾",
 [51]="小毛毛雨",[53]="毛毛雨",[55]="浓毛毛雨",[56]="冻毛毛雨",[57]="强冻毛毛雨",
 [61]="小雨",[63]="中雨",[65]="大雨",[66]="冻雨",[67]="强冻雨",
 [71]="小雪",[73]="中雪",[75]="大雪",[77]="米雪",[80]="小阵雨",[81]="阵雨",[82]="强阵雨",
 [85]="阵雪",[86]="强阵雪",[95]="雷雨",[96]="雷雨伴冰雹",[97]="强雷雨",[99]="强雷雨伴冰雹"}
local function rounded(val)
  if type(val)=="number" and val==val and math.abs(val)<1000 then return ("%.0f"):format(val) end
end
local function offset_seconds(n)
  if type(n)=="number" and n==math.floor(n) and math.abs(n)<=14*3600 then return n end
end
local function solar_time(values,day)
  local iso=type(values)=="table" and values[1]
  if not day or type(iso)~="string" then return nil end
  local date,h,m=iso:match("^(%d%d%d%d%-%d%d%-%d%d)T(%d%d):(%d%d)$")
  if date~=day or tonumber(h)>23 or tonumber(m)>59 then return nil end
  return h..":"..m
end
function M.parse(obj)
  if type(obj)~="table" or type(obj.current)~="table" then return nil end
  local c=obj.current
  local t=rounded(c.temperature_2m)
  if not t then return nil end
  local d=type(obj.daily)=="table" and obj.daily or {}
  local function first(v) return type(v)=="table" and rounded(v[1]) or nil end
  local at=type(c.time)=="string" and c.time:match("T(%d%d:%d%d)$") or nil
  local day=type(d.time)=="table" and type(d.time[1])=="string"
    and d.time[1]:match("^%d%d%d%d%-%d%d%-%d%d$") or nil
  return {condition=descriptions[c.weather_code] or "天气未知", temp=t,
    code=descriptions[c.weather_code] and c.weather_code or nil,
    speed=valid_coord(c.wind_speed_10m,500) and math.max(0,c.wind_speed_10m) or nil,
    direction=valid_coord(c.wind_direction_10m,360) and c.wind_direction_10m or nil,
    cover=valid_coord(c.cloud_cover,100) and c.cloud_cover/100 or nil,
    day=day, rise=solar_time(d.sunrise,day), set=solar_time(d.sunset,day),
    offset=offset_seconds(obj.utc_offset_seconds),
    feels=rounded(c.apparent_temperature),humidity=rounded(c.relative_humidity_2m),
    low=first(d.temperature_2m_min), high=first(d.temperature_2m_max), at=at}
end
local function offline()
  local v=tostring(vim.env.NVIM_OFFLINE or ""):lower()
  return v=="1" or v=="true" or v=="yes"
end
local curl_errors={
  [5]="代理解析失败",[6]="天气域名解析失败",[7]="天气服务连接失败",
  [18]="天气数据不完整",[28]="天气请求超时",[35]="天气加密连接失败",
  [52]="天气服务无响应",[55]="天气请求发送失败",[56]="天气连接中断",
  [60]="天气证书验证失败",[63]="天气响应过大",
}
local function request(url,cb)
  if vim.fn.executable("curl")~=1 then cb(nil,"找不到 curl");return end
  local ok=pcall(vim.system,{"curl","-q","--fail","--silent","--show-error","--proto","=https",
    "--connect-timeout","6","--max-time","12","--max-filesize","131072",
    "--write-out","\\n%{http_code}",url},{text=true},function(result)
    vim.schedule(function()
      -- Keep the status separate from the JSON. Never print URLs or raw stderr.
      local body=result.stdout or ""
      local status=tonumber(body:match("\n(%d%d%d)$"))
      if status then body=body:sub(1,-5) end
      if status==429 then return cb(nil,"天气请求受限 (HTTP 429)") end
      if status and status>=400 then
        return cb(nil,"天气服务错误 (HTTP "..status..")",status==408 or status>=500)
      end
      if result.code~=0 then
        local code=result.code
        return cb(nil,curl_errors[code] or ("天气请求失败 (curl "..code..")"),
          curl_errors[code]~=nil and code~=60 and code~=63)
      end
      local valid,d=pcall(vim.json.decode,body)
      if not valid or type(d)~="table" then return cb(nil,"天气数据格式异常",true) end
      if d.error then return cb(nil,"天气服务拒绝请求") end
      cb(d)
    end)
  end)
  if not ok then cb(nil,"无法启动天气请求") end
end
function M.refresh(redraw, force)
  local config=get_config()
  if not config or config.enabled==false or offline() or S.busy or (not force and (S.next_at or 0)>os.time()) then return end
  S.busy=true
  local url=("https://api.open-meteo.com/v1/forecast?latitude=%.3f&longitude=%.3f"):format(config.latitude,config.longitude)
    .."&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,wind_direction_10m,cloud_cover"
    .."&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto&forecast_days=1"
  local function fetch(retried)
    if S.config~=config then return end
    if offline() then S.busy=false;return end
    request(url,function(result,err,transient)
      if S.config~=config then return end
      local parsed=M.parse(result)
      if parsed then
        S.weather,S.error,S.failures=parsed,nil,0
        local now=os.time()
        local until_midnight=parsed.offset and 86400-(now+parsed.offset)%86400 or 86400
        S.next_at=now+math.min(1800,until_midnight)
      else
        transient=transient or result~=nil
        -- Only the first transient failure gets a fast retry. Keep the busy
        -- flag set so dashboard ticks cannot launch concurrent requests.
        if transient and not retried and (S.failures or 0)==0 then
          S.error=(err or "未返回温度").."，正在重试"
          vim.defer_fn(function() fetch(true) end,1500)
          return
        end
        S.failures=math.min(3,(S.failures or 0)+1)
        S.error=err or "未返回温度"
        S.next_at=os.time()+(transient and ({30,90,300})[S.failures] or 300)
      end
      S.busy=false
      if redraw then vim.schedule(redraw) end
    end)
  end
  fetch(false)
end
local MONTHS={jan=1,feb=2,mar=3,apr=4,may=5,jun=6,jul=7,aug=8,sep=9,oct=10,nov=11,dec=12}
local function days_from_civil(y,m,d)
  if m<=2 then y=y-1 end
  local era=math.floor(y/400)
  local yoe=y-era*400
  local mp=m+(m>2 and -3 or 9)
  local doy=math.floor((153*mp+2)/5)+d-1
  local doe=yoe*365+math.floor(yoe/4)-math.floor(yoe/100)+doy
  return era*146097+doe-719468
end
function M.parse_http_date(headers)
  if type(headers)~="string" then return nil end
  local d,mon,y,hh,mm,ss=headers:match("[Dd][Aa][Tt][Ee]:%s*%a+,%s*(%d%d?)%s+(%a%a%a)%s+(%d%d%d%d)%s+(%d%d):(%d%d):(%d%d)%s+GMT")
  local m=mon and MONTHS[mon:lower()]
  if not (d and m and y and hh and mm and ss) then return nil end
  local days=days_from_civil(tonumber(y),m,tonumber(d))
  return days*86400+tonumber(hh)*3600+tonumber(mm)*60+tonumber(ss)
end
local TIME_URLS={"https://www.bing.com","https://api.open-meteo.com/v1/forecast","https://www.cloudflare.com"}
function M.sync_time(redraw, force)
  if offline() or S.time_busy or vim.fn.executable("curl")~=1 then return end
  local now=os.time()
  if not force and (S.time_next_at or 0)>now then return end
  S.time_busy=true
  S.time_next_at=now+1800
  local function try_idx(i)
    if i>#TIME_URLS then
      S.time_busy=false
      S.time_next_at=os.time()+300
      return
    end
    local ok=pcall(vim.system,{"curl","-q","--head","--silent","--show-error","--proto","=https",
      "--connect-timeout","3","--max-time","5",TIME_URLS[i]},{text=true},function(result)
      vim.schedule(function()
        local server_utc=result.code==0 and M.parse_http_date(result.stdout or "") or nil
        if server_utc then
          S.time_offset=server_utc-os.time()
          S.time_synced=true
          S.time_busy=false
          S.time_next_at=os.time()+1800
          if redraw then redraw() end
        else
          try_idx(i+1)
        end
      end)
    end)
    if not ok then try_idx(i+1) end
  end
  try_idx(1)
end
function M.time_offset()
  return S.time_offset or 0, S.time_synced==true
end
local function daylight(now)
  local cfg=get_config()
  local d=cfg and cfg.enabled~=false and not offline() and S.weather or nil
  if not d or not d.offset then return nil end
  local city=now+d.offset
  return d,city,d.day==os.date("!%Y-%m-%d",city)
end
function M.clock(now)
  local effective=now or (os.time()+(S.time_offset or 0))
  local _,city=daylight(effective)
  local display=city and os.date("!%H:%M:%S",city) or os.date("%H:%M:%S",effective)
  return (city and "城市时间 " or "本机时间 ")..display, display:sub(1,5)
end
function M.light(season,now)
  now=now or os.time()
  local _,t=M.clock(now)
  local rise,set=M.sun(now)
  return require("jieqi.landscape").light(season,t,rise,set)
end
function M.sun(now)
  local d,city,today=daylight(now or os.time())
  if not today then return nil end
  return d.rise,d.set,os.date("!%H:%M",city)
end
function M.phase(now)
  local rise,set,local_time=M.sun(now)
  if not rise or not set or rise>=set then return nil end
  local function at(t) return tonumber(t:sub(1,2))*60+tonumber(t:sub(4,5)) end
  local t,a,b=at(local_time),at(rise),at(set)
  if math.abs(t-a)<=25 then return "dawn",math.max(0,math.min(1,(t-a+25)/50)) end
  if math.abs(t-b)<=25 then return "dusk",math.max(0,math.min(1,(t-b+25)/50)) end
  return t>a and t<b and "day" or "night"
end
function M.sky(mode)
  if mode=="season" then return nil end
  local cfg=get_config()
  if not cfg or cfg.enabled==false or offline() then return nil end
  -- Never invent snowfall while waiting for an enabled city's first forecast.
  return require("jieqi.sky").profile(S.weather)
end
function M.lines(now)
  local config=get_config()
  if not config then return {"天气未设置 · :JieqiWeatherCity 城市名"} end
  local place=clean(config.name)
  if config.enabled==false then return {place.." · 天气已关闭"} end
  if offline() then return {place.." · 离线，未查询天气"} end
  local d=S.weather
  if not d then return {place.." · "..(S.error or "正在查询天气")} end
  local first=place.." · "..d.condition.."  "..d.temp.."°C"
  if d.low and d.high then first=first.."（"..d.low.."～"..d.high.."°C）" end
  local more={}
  if d.feels then more[#more+1]="体感 "..d.feels.."°C" end
  if d.humidity then more[#more+1]="湿度 "..d.humidity.."%" end
  if d.at then more[#more+1]=d.at end
  more[#more+1]=S.error and "上次数据" or "Open-Meteo"
  local lines={first,table.concat(more,"  ·  ")}
  local rise,set=M.sun(now)
  if rise or set then lines[#lines+1]="日出 "..(rise or "—").."  ·  日落 "..(set or "—") end
  return lines
end
local function notify(msg,level) vim.notify(msg,level or vim.log.levels.INFO,{title="节序天气"}) end
local function search(name,cb)
  local enc=name:gsub("[^A-Za-z0-9_.~-]",function(c) return ("%%%02X"):format(c:byte()) end)
  request("https://geocoding-api.open-meteo.com/v1/search?language=zh&count=8&name="..enc,function(data,err)
    if not data then cb(nil,err);return end
    local choices={}
    for _,place in ipairs(type(data.results)=="table" and data.results or {}) do
      if validate(place) then choices[#choices+1]=place end
    end
    cb(choices)
  end)
end
-- Big cities first; GeoNames also returns same-name villages.
local city_rank={PPLC=1,PPLA=2,PPLA2=3,PPLA3=4,PPLA4=5,PPL=6}
local function city_label(loc)
  local parts,seen={clean(loc.name)},{[clean(loc.name)]=true}
  for _,field in ipairs({"admin1","admin2","country"}) do
    local value=clean(loc[field])
    if value~="" and not seen[value] then parts[#parts+1]=value;seen[value]=true end
  end
  return table.concat(parts," · ")
end
local function city_sort(choices)
  table.sort(choices,function(a,b)
    local ra,rb=city_rank[a.feature_code] or 9,city_rank[b.feature_code] or 9
    if ra~=rb then return ra<rb end
    return (tonumber(a.population) or 0)>(tonumber(b.population) or 0)
  end)
end
local function needs_suffix(name)
  return name:find("[市州区县盟旗]$")==nil
end
function M.choose(city,redraw)
    if offline() then notify("当前为离线模式，未搜索城市",vim.log.levels.WARN);return end
    local dial=clean(city)
    if #dial<2 then return end
    local function select_city(choices)
      city_sort(choices)
      vim.ui.select(choices,{prompt="选择天气城市", format_item=city_label},function(choice)
        if not choice then return end
        local prior=get_config()
        local config={name=clean(choice.name),latitude=choice.latitude,longitude=choice.longitude,
          enabled=not prior or prior.enabled~=false}
        local good,err2=state.write("weather",config)
        if not good then notify(tostring(err2 or "无法保存城市"),vim.log.levels.WARN);return end
        S={config=config,config_loaded=true}
        M.refresh(redraw,true)
        if redraw then redraw() end
      end)
    end
    local function pick(choices,used)
      if #choices>0 then select_city(choices);return end
      -- Some places (e.g. 厦门) only match with the 市 suffix in GeoNames.
      if used==dial and needs_suffix(dial) then
        search(dial.."市",function(retried,err)
          if not retried then notify(err or "无法查询城市",vim.log.levels.WARN);return end
          pick(retried,dial.."市")
        end)
        return
      end
      notify("没有找到城市，可试中文拼音或英文地名。")
    end
    search(dial,function(choices,err)
      if not choices then notify(err or "无法查询城市",vim.log.levels.WARN);return end
      pick(choices,dial)
    end)
end
function M.commands(redraw)
  vim.api.nvim_create_user_command("JieqiWeatherCity",function(args) M.choose(args.args,redraw) end,
    {nargs="+",force=true})
  vim.api.nvim_create_user_command("JieqiWeather",function()
    M.refresh(function() if redraw then redraw() end; notify(table.concat(M.lines(),"\n")) end,true)
    notify(table.concat(M.lines(),"\n"))
  end,{force=true})
end
return M

