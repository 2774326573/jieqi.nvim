-- Full-screen 184x106 international holiday close-up scenes, sharing the same
-- 24-slot daylight/dusk palette and bounded primitive pipeline as festival_close.lua.
-- Chinese traditional festivals always keep visual priority; overlapping dates merge titles only.
local mix = require("jieqi.lantern_street").mix
local M = {}

local floor, abs, sin, cos = math.floor, math.abs, math.sin, math.cos
local function clamp(x) return math.max(0, math.min(1, x)) end

M.holidays = {
  ["01-01"] = { id = "new_year", name = "元旦", label = "元旦 · 钟楼跨年" },
  ["02-14"] = { id = "valentines", name = "情人节", label = "情人节 · 河岸灯桥" },
  ["05-01"] = { id = "labor_day", name = "劳动节", label = "劳动节 · 晴日林荫" },
  ["10-31"] = { id = "halloween", name = "万圣节", label = "万圣节 · 秋夜南瓜巷" },
  ["12-25"] = { id = "christmas", name = "圣诞节", label = "圣诞节 · 雪夜松灯" },
}

local colors = {
  -- 1..2 sky, 3..4 hills, 5..8 walls/roof, 9..12 ground, 13..17 lights/accents, 18..23 people/trees, 24 sky highlight
  new_year = {
    "6A85A6", "B8C5D6", "4C607A", "33435C", "5A6678", "7C8696", "3E4757", "262E3D",
    "6E7480", "8E929C", "B8BCC4", "4E5461", "E06354", "F8C96D", "9E4246", "8C6854",
    "FFF2C2", "1F2736", "445066", "B8524C", "C89878", "6E5548", "4D6A5B", "8FD3F4",
  },
  valentines = {
    "7C8AB0", "D2B3C2", "6F6C8A", "464463", "7D6274", "A88592", "543E52", "35283B",
    "787284", "998D9C", "C8BAC4", "5E5466", "D66B88", "F5B8C6", "8E4460", "9C6E7C",
    "FFE5C2", "29273D", "544E6B", "C25B78", "CFA08E", "7A5B63", "596B62", "F7D2DF",
  },
  labor_day = {
    "7EB4D4", "CDE0E8", "689682", "45705E", "8EA38E", "B4C2A8", "536E5A", "344A3D",
    "7D9473", "A8B594", "D4DEC0", "5D7356", "E6A94A", "F8DE88", "B37538", "8E7B58",
    "FFF5CC", "2A3B36", "4E665C", "C96B4B", "D4A482", "7D5D46", "4A7A50", "E6F2D8",
  },
  halloween = {
    "5D6B84", "A8928C", "584C63", "3A3147", "594854", "7D6568", "3B2D38", "241C26",
    "5E5459", "7D6E6B", "A69588", "443B42", "E67A2E", "F7B64D", "9C471E", "7A5644",
    "FFE48F", "1E1924", "42384D", "B5542A", "C49474", "5C4338", "4D5E3C", "F7DF9C",
  },
  christmas = {
    "6D8CA8", "C4D4E0", "556F8A", "374B63", "7A584C", "A37B66", "4C3632", "2E2326",
    "8CA0B2", "B5C7D6", "DCE8F2", "63778A", "D64B45", "F7C868", "913538", "8A644D",
    "FFF0BE", "222D3D", "45566E", "B84440", "CCA082", "6E4E3D", "2F6344", "E8F4FC",
  },
}

function M.match(iso)
  if type(iso) ~= "string" then
    return nil
  end
  local md = iso:match("^%d%d%d%d%-(%d%d%-%d%d)$")
  return md and M.holidays[md] or nil
end

function M.view(iso, clock)
  local hit = M.match(iso)
  if not hit then
    return nil
  end
  local h, m
  if type(clock) == "string" then
    h, m = clock:match("^(%d%d):(%d%d)$")
  end
  local day = (h and m) and (math.max(0, math.min(1439, tonumber(h) * 60 + tonumber(m))) / 1440) or 0.5
  return {
    id = hit.id,
    name = hit.name,
    label = hit.label,
    stage = "festival",
    near = 1,
    day = day,
    international = true,
  }
end

local function shade(x, f)
  local n = tonumber(x, 16)
  local function c(d) return floor((floor(n / d) % 256) * f + .5) end
  return ("#%02x%02x%02x"):format(c(65536), c(256), c(1))
end

function M.palette(v, light)
  local target = colors[v.id]
  local pal = {}
  local dusk = clamp((.56 - light.daylight) / .40)
  local warm = ({
    new_year = "#FFD07A",
    valentines = "#FFBCD0",
    labor_day = "#FFE89E",
    halloween = "#FF9E3D",
    christmas = "#FFD580",
  })[v.id] or "#FFD580"
  local step = clamp((v.near - .4) / .6)
  for i, c in ipairs(target) do
    local night = mix(shade(c, i < 5 and .34 or .40), i < 5 and "#202A45" or "#262334", .36)
    pal[i] = mix(night, "#" .. c, light.daylight)
  end
  for _, i in ipairs({ 13, 14, 16, 17 }) do
    pal[i] = mix(pal[i], warm, dusk * step * (i == 17 and .92 or i == 14 and .70 or .34))
  end
  if v.id == "halloween" then
    pal[24] = mix(pal[24], "#FFF0B8", dusk * .90)
  elseif v.id == "christmas" then
    pal[24] = mix(pal[24], "#D8ECFA", dusk * .55)
  elseif v.id == "new_year" then
    pal[24] = mix(pal[24], "#9EE4FF", dusk * .80)
  end
  return pal
end

-- Same 184x106 normalized canvas & primitives as festival_close.lua
local X, Y = 184, 106
local function painter()
  local p = {}
  local function region(c, x0, y0, x1, y1, inside)
    local l, r = math.max(0, math.ceil(x0 * (X - 1))), math.min(X - 1, floor(x1 * (X - 1)))
    local a, b = math.max(0, math.ceil(y0 * (Y - 1))), math.min(Y - 1, floor(y1 * (Y - 1)))
    for j = a, b do
      local y = j / (Y - 1)
      for i = l, r do
        if not inside or inside(i / (X - 1), y) then p[j * X + i] = c end
      end
    end
  end
  local function rect(c, x, y, w, h) region(c, x, y, x + w, y + h) end
  local function ell(c, x, y, w, h)
    region(c, x - w, y - h, x + w, y + h, function(a, b) return ((a - x) / w) ^ 2 + ((b - y) / h) ^ 2 <= 1 end)
  end
  local function poly(c, ...)
    local q = { ... }
    local xmin, ymin, xmax, ymax = 1, 1, 0, 0
    for i = 1, #q, 2 do
      xmin, ymin = math.min(xmin, q[i]), math.min(ymin, q[i + 1])
      xmax, ymax = math.max(xmax, q[i]), math.max(ymax, q[i + 1])
    end
    region(c, xmin, ymin, xmax, ymax, function(x, y)
      local hit = false
      local j = #q - 1
      for i = 1, #q, 2 do
        local a, b = q[i + 1], q[j + 1]
        if (a > y) ~= (b > y) and x < (q[j] - q[i]) * (y - a) / (b - a) + q[i] then hit = not hit end
        j = i
      end
      return hit
    end)
  end
  local function line(c, x, y, b, d, w)
    w = w or .005
    local dx, dy = b - x, d - y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < .0001 then return end
    local nx, ny = -dy * w / len, dx * w / len
    poly(c, x + nx, y + ny, b + nx, d + ny, b - nx, d - ny, x - nx, y - ny)
  end
  return { p = p, r = rect, e = ell, g = poly, l = line }
end

local function base(d)
  d.r(1, 0, 0, 1, 1); d.r(2, 0, .31, 1, .29)
  d.g(3, 0, .46, .12, .34, .24, .39, .38, .28, .56, .43, .71, .33, .84, .39, 1, .35, 1, .66, 0, .66)
  d.g(4, 0, .50, .15, .42, .30, .48, .48, .39, .64, .52, .82, .42, 1, .48, 1, .70, 0, .70)
  d.r(9, 0, .58, 1, .42)
end

local function ground(d, top, lo)
  d.g(10, 0, top, 1, top - .015, 1, 1, 0, 1)
  for i = 1, 7 do
    local y = top + i * i * .006
    d.l(12, 0, y, 1, y - .008, .003)
  end
  for i = -3, 6 do d.l(lo or 11, .49 + i * .026, top, .5 + i * .21, 1, .003) end
end

local path=require("jieqi.scene_path")
local sky=require("jieqi.sky")
local function stroll(d,t,a,b,coat,seconds,offset,action)
  return path.actor(d,t,a,b,coat,coat==19 and 18 or 15,coat==23 and 24 or 16,seconds,offset,action)
end
local function street_lamp(d, x, top, bot, t)
  local glow = t and (sin(t * 2.5 + x * 11) > -.6) or true
  d.r(8, x - .005, top, .010, bot - top)
  d.r(8, x - .016, bot - .025, .032, .025)
  d.g(8, x - .022, top, x + .022, top, x + .014, top - .022, x - .014, top - .022)
  d.e(14, x, top + .018, .024, .032)
  d.e(glow and 17 or 14, x, top + .018, .013, .020)
end

local function christmas(d, v, _L, t)
  base(d); ground(d, .68, 24)
  local r, e, g, l = d.r, d.e, d.g, d.l
  -- Left snow-roofed timber cottage with warm glowing windows & chimney smoke
  r(5, .04, .39, .26, .31)
  g(7, .01, .41, .17, .23, .33, .41, .31, .44, .17, .27, .03, .44)
  g(24, .02, .40, .17, .22, .32, .40, .30, .42, .17, .25, .04, .42)
  r(8, .22, .20, .032, .12) -- chimney
  for i = 1, 5 do
    local dy = ((v.ambient or t or .3) * .06 + i * .035) % .16
    e(24, .236 + sin(i * 1.7 + (v.ambient or t or 0)) * .018, .19 - dy, .014 + dy * .08, .016)
  end
  for _, wx in ipairs({ .09, .19 }) do
    r(17, wx, .48, .055, .09)
    l(8, wx + .027, .48, wx + .027, .57, .003)
    l(8, wx, .525, wx + .055, .525, .003)
  end
  r(8, .145, .58, .045, .12)

  for i=1,6 do
    local y=.403+i*.044
    l(22,.043,y,.294,y,.0018)
  end
  r(22,.156,.594,.023,.088); e(14,.174,.642,.004,.007)

  -- Right warm-lit town facade
  r(6, .74, .34, .26, .35)
  g(7, .72, .35, .87, .22, 1.01, .35)
  g(24, .73, .34, .87, .21, 1.0, .34, .98, .36, .87, .24, .75, .36)
  for _, wx in ipairs({ .78, .88 }) do
    r(17, wx, .43, .052, .085)
    r(17, wx, .56, .052, .085)
    l(8, wx + .026, .43, wx + .026, .515, .003)
    l(8, wx + .026, .56, wx + .026, .645, .003)
  end

  -- Center grand plaza Christmas tree
  r(22, .475, .64, .050, .10)
  local tiers = {
    { .64, .185, .52 }, { .55, .155, .43 }, { .46, .125, .34 }, { .37, .092, .25 }, { .28, .055, .17 },
  }
  for _, tr in ipairs(tiers) do
    g(23, .50 - tr[2], tr[1], .50, tr[3], .50 + tr[2], tr[1])
    g(24, .50 - tr[2] * .88, tr[1] - .006, .50, tr[3] + .02, .50 + tr[2] * .88, tr[1] - .006,
      .50 + tr[2] * .76, tr[1] + .012, .50, tr[3] + .04, .50 - tr[2] * .76, tr[1] + .012)
  end
  for i=1,5 do
    local y=.23+i*.076
    local w=.018+i*.020
    for j=-4,3 do
      local x=.5+j*w/4
      l(j%2==0 and 17 or 14,x,y+.015*(1-(j/4)^2),
        x+w/4,y+.015*(1-((j+1)/4)^2),.0018)
    end
  end
  -- Top star
  e(14, .50, .155, .020, .028); e(17, .50, .155, .011, .016)
  -- Garland ornaments (red=13, gold=14, bright=17)
  local phase = floor((v.ambient or t or 0) * 2.5)
  local bulbs = {
    { .42, .61 }, { .50, .60 }, { .58, .61 }, { .44, .52 }, { .52, .51 }, { .56, .53 },
    { .46, .43 }, { .53, .42 }, { .48, .33 }, { .52, .34 }, { .50, .25 },
  }
  for i, b in ipairs(bulbs) do
    local col = ((i + phase) % 3 == 0) and 17 or (i % 2 == 0 and 13 or 14)
    e(col, b[1], b[2], .009, .013)
  end
  -- Wrapped gift boxes under the tree
  r(13, .41, .70, .042, .045); r(14, .428, .70, .007, .045)
  r(14, .54, .71, .045, .038); r(13, .559, .71, .007, .038)

  sky.outside(d,v,v.snow_time or t or .2,64,0,0,1,1)
  street_lamp(d, .34, .47, .70, t)
  street_lamp(d, .67, .47, .70, t)
  stroll(d,t,{.612,.762,.159},{.763,.922,.267},19,7,.35,"gift")
  stroll(d,t,{.377,.779,.167},{.26,.973,.304},20,7,.52,"lantern")
  e(8,.896,.93,.079,.020);r(13,.832,.856,.126,.073);r(14,.885,.856,.017,.073)
  g(15,.832,.856,.851,.825,.965,.825,.958,.856);l(14,.888,.850,.911,.832,.004)
end

local function halloween(d, _v, _L, t)
  base(d); ground(d, .67, 12)
  local r, e, g, l = d.r, d.e, d.g, d.l
  -- Large harvest moon behind wispy clouds
  e(24, .74, .21, .072, .115)
  e(17, .74, .21, .056, .090)
  g(2, .63, .23, .86, .21, .84, .25, .65, .26)

  -- Left & right pointed-gable old town houses framing the lane
  r(5, 0, .32, .29, .40)
  g(7, -.02, .33, .14, .14, .31, .33)
  r(6, .71, .30, .30, .42)
  g(7, .69, .31, .86, .12, 1.02, .31)
  for i=1,7 do
    local y=.334+i*.042
    l(22,0,y,.286,y,.0018); l(8,.718,y-.021,1,y-.021,.0018)
  end
  r(8,.129,.557,.053,.146);r(22,.139,.565,.033,.129)
  r(8,.827,.547,.053,.146);r(22,.837,.555,.033,.129)
  -- Warm attic & porch windows
  for _, wx in ipairs({ .08, .18, .77, .87 }) do
    r(14, wx, .43, .048, .085)
    r(17, wx + .008, .445, .032, .055)
    l(8, wx + .024, .43, wx + .024, .515, .003)
  end
  -- Porch steps & wrought-iron fence
  r(8, .28, .58, .05, .14); r(8, .67, .58, .05, .14)
  for i = 0, 7 do
    local fx = .31 + i * .054
    l(8, fx, .61, fx, .69, .003)
  end
  l(8, .31, .63, .70, .63, .004)

  -- Row of glowing jack-o'-lanterns along porch & lane
  local flicker = floor((_v.ambient or t or 0) * 3) % 2 == 0
  local pumpkins = { { .17, .74, .046 }, { .28, .70, .036 }, { .72, .70, .036 }, { .83, .75, .048 }, { .50, .71, .032 } }
  for i, pk in ipairs(pumpkins) do
    local cx, cy, s = pk[1], pk[2], pk[3]
    r(23, cx - s * .14, cy - s * 1.15, s * .28, s * .38)
    e(13, cx, cy, s, s * .92)
    e(14, cx - s * .22, cy, s * .42, s * .82)
    l(15,cx-s*.54,cy-s*.63,cx-s*.67,cy+s*.52,.0019)
    l(15,cx+s*.46,cy-s*.62,cx+s*.58,cy+s*.57,.0019)
    local eye = ((i % 2 == 0) == flicker) and 17 or 14
    e(eye, cx - s * .36, cy - s * .18, s * .17, s * .20)
    e(eye, cx + s * .36, cy - s * .18, s * .17, s * .20)
    l(eye, cx - s * .42, cy + s * .28, cx + s * .42, cy + s * .28, s * .14)
  end

  street_lamp(d, .36, .45, .69, t)
  street_lamp(d, .64, .45, .69, t)
  stroll(d,t,{.56,.739,.138},{.714,.893,.237},19,7,.51,"lantern")
  stroll(d,t,{.46,.781,.170},{.30,.964,.297},20,8,.43,"gift")
  e(8,.119,.936,.084,.022);e(15,.119,.896,.077,.067)
  e(13,.112,.886,.063,.060);e(14,.11,.875,.043,.049)
  l(22,.122,.835,.132,.808,.008)
  g(8,.077,.879,.101,.862,.104,.885);g(8,.14,.88,.153,.862,.169,.886)
end

local function new_year(d, _v, _L, t)
  base(d); ground(d, .68, 11)
  local r, e, g, l = d.r, d.e, d.g, d.l
  -- In the full canvas the particle layer supplies the fireworks.
  for j, f in ipairs(_v.ambient and {} or { { .18, .17, .12 }, { .82, .14, .13 }, { .50, .09, .09 } }) do
    local phase = (j * .29 + (t or .3) * .28) % 1
    local x, y, sp = f[1], f[2], f[3] * (.45 + .55 * phase)
    local ink = j == 2 and 24 or (j == 1 and 14 or 13)
    for i = 1, 14 do
      local a = i * math.pi * 2 / 14 + j * .25
      local dx, dy = cos(a) * sp, sin(a) * sp * .9
      l(ink, x + dx * .35, y + dy * .35, x + dx * .78, y + dy * .78, .0032)
      e(i % 3 == 0 and 17 or ink, x + dx, y + dy + .005, .0045, .007)
    end
  end

  -- Left & right plaza arcades
  r(5, 0, .42, .33, .28); r(6, .67, .42, .33, .28)
  for _, wx in ipairs({ .06, .15, .24, .72, .81, .90 }) do
    r(14, wx, .49, .042, .085); r(17, wx + .008, .505, .026, .055)
  end

  -- Center clock tower
  r(5, .41, .26, .18, .44)
  g(7, .39, .27, .50, .12, .61, .27)
  r(8, .495, .07, .010, .06) -- spire
  for i=0,8 do
    local y=.283+i*.042
    l(22,.411,y,.588,y,.0018)
  end
  l(8,.424,.268,.424,.696,.0025);l(8,.575,.268,.575,.696,.0025)
  -- Illuminated clock face
  e(8, .50, .37, .058, .088)
  e(17, .50, .37, .047, .072)
  l(8, .50, .37, .50, .315, .004)
  l(8, .50, .37, .53, .37, .0035)
  for i=1,12 do
    local a=i*math.pi/6
    e(8,.50+cos(a)*.038,.37+sin(a)*.061,.003,.004)
  end
  e(14,.50,.37,.005,.008)
  -- Tower archway
  r(8, .455, .56, .09, .14); e(17, .50, .59, .035, .05)

  street_lamp(d, .35, .48, .70, t)
  street_lamp(d, .65, .48, .70, t)
  stroll(d,t,{.518,.722,.122},{.561,.824,.167},19,6,.20)
  stroll(d,t,{.638,.785,.164},{.821,.923,.267},23,8,.28)
  stroll(d,t,{.384,.799,.177},{.249,.966,.285},20,8,.52,"greet")
end

local function valentines(d, _v, _L, t)
  base(d)
  local r, e, g, l = d.r, d.e, d.g, d.l
  -- Calm canal water reflecting twilight sky & warm lamps
  r(4, 0, .60, 1, .40)
  for i = 1, 14 do
    local y = .64 + i * .024
    local w = .04 + (i % 4) * .02
    local x = ((i * .27 + sin((_v.ambient or t or 0) + i) * .02) % .9) + .05
    l(i % 3 == 0 and 14 or 24, x - w, y, x + w, y, .003)
  end
  -- Stone arched footbridge across the river
  g(6, .12, .62, .35, .48, .65, .48, .88, .62, .88, .68, .12, .68)
  e(4, .50, .69, .24, .13) -- arch opening over water
  g(8, .14, .58, .35, .44, .65, .44, .86, .58, .86, .60, .65, .46, .35, .46, .14, .60)
  for i=1,12 do
    local a=i*math.pi/13
    l(22,.50+cos(a)*.248,.69-sin(a)*.145,
      .50+cos(a)*.263,.69-sin(a)*.164,.0021)
  end
  for i=0,12 do
    local x=.19+i*.051
    local y=.441+math.max(0,math.abs(x-.5)-.15)*.66
    l(22,x,y-.029,x,y+.015,.0019)
  end
  -- Foreground riverbank promenade
  g(10, 0, .75, 1, .73, 1, 1, 0, 1)
  -- Flower stall on left bank
  r(5, .05, .60, .18, .18)
  g(13, .03, .61, .25, .61, .23, .55, .05, .55)
  for i = 0, 4 do
    e(i % 2 == 0 and 13 or 14, .08 + i * .032, .68, .016, .022)
  end

  street_lamp(d, .29, .41, .60, t)
  street_lamp(d, .71, .41, .60, t)
  -- Water reflection of lamps
  for i = 1, 5 do
    local shift = sin((_v.ambient or t or 0) * 2 + i) * .008
    l(17, .29 - .02 + shift, .68 + i * .022, .29 + .02 + shift, .68 + i * .022, .004)
    l(17, .71 - .02 - shift, .68 + i * .022, .71 + .02 - shift, .68 + i * .022, .004)
  end
  -- Couple strolling on bridge & bank
  stroll(d,t,{.40,.485,.124},{.57,.485,.124},19,7,.49)
  stroll(d,t,{.445,.485,.118},{.615,.492,.133},20,7,.49)
  -- The front bridge railing passes in front of their legs.
  l(22,.363,.464,.653,.471,.004)
  for i=0,6 do local x=.365+i*.048; l(22,x,.466,x,.506,.0027) end
  stroll(d,t,{.662,.800,.178},{.857,.967,.277},20,7,.37,"flower")
end

local function labor_day(d, _v, _L, t)
  base(d)
  local r, e, g, l = d.r, d.e, d.g, d.l
  -- Bright sun & soft clouds
  e(17, .78, .17, .052, .082)
  e(24, .22, .18, .09, .035); e(24, .28, .16, .07, .032)
  e(24, .58, .22, .08, .030)

  -- Sunlit park lawn & central stone promenade
  r(9, 0, .58, 1, .42)
  g(11, .42, .58, .58, .58, .76, 1, .24, 1)
  for i = 1, 6 do
    local y = .62 + i * i * .009
    l(12, .42 - i * .025, y, .58 + i * .025, y, .003)
  end
  -- Lush avenue trees left & right
  for _, tr in ipairs({ { .12, .66, .11 }, { .27, .61, .085 }, { .73, .61, .085 }, { .88, .66, .11 } }) do
    r(22, tr[1] - .014, tr[2] - .18, .028, .20)
    e(23, tr[1], tr[2] - .24, tr[3], tr[3] * 1.15)
    e(14, tr[1] - tr[3] * .28, tr[2] - .28, tr[3] * .45, tr[3] * .50)
  end
  for i=0,14 do
    local x=(i*.173)%1
    local y=.738+(i*.043)%.192
    if x<.23 or x>.76 then
      l(23,x,y+.020,x+.008,y,.002)
      e(i%3==0 and 13 or 17,x+.008,y,.004,.006)
    end
  end
  -- Wooden park bench on left lawn
  r(22, .16, .74, .14, .022); r(22, .16, .775, .14, .016)
  r(8, .175, .74, .012, .08); r(8, .275, .74, .012, .08)
  l(21,.163,.743,.296,.743,.0024)
  l(21,.163,.777,.296,.777,.0024)

  stroll(d,t,{.567,.728,.130},{.684,.856,.224},19,7,.54)
  stroll(d,t,{.474,.765,.160},{.328,.974,.302},20,8,.46,"flag")
  for i=1,6 do
    local x=.046+i*.029;local y=.955-i%3*.036
    l(23,x,y+.053,x,y,.005);e(14,x,y,.018,.016);e(15,x,y,.006,.007)
  end
end

local scenes = {
  christmas = christmas,
  halloween = halloween,
  new_year = new_year,
  valentines = valentines,
  labor_day = labor_day,
}

function M.sample(v, light, t)
  local d = painter()
  d.drop_time = v.drop_time
  d.actor_time,d.seed=v.actor_time,v.actor_seed
  local fn = scenes[v.id]
  if fn then
    fn(d, v, light, t)
  else
    base(d); ground(d, .68)
  end
  local p = d.p
  return function(u, y)
    local x = math.max(0, math.min(X - 1, floor(u * (X - 1) + .5)))
    local j = math.max(0, math.min(Y - 1, floor(y * (Y - 1) + .5)))
    return p[j * X + x] or 1
  end
end

return M
