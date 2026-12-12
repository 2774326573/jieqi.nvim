-- Optional international calendar holidays (opt-out via :JieqiSettings or vim.g.jieqi_international = 0).
-- Chinese traditional festivals always keep visual priority; overlapping dates merge titles only.
local M = {}

M.holidays = {
  ["01-01"] = { id = "new_year", name = "元旦", label = "元旦 · 新年伊始" },
  ["02-14"] = { id = "valentines", name = "情人节", label = "情人节 · 玫瑰暖夜" },
  ["05-01"] = { id = "labor_day", name = "劳动节", label = "劳动节 · 春日晴光" },
  ["10-31"] = { id = "halloween", name = "万圣节", label = "万圣节 · 南瓜灯夜" },
  ["12-25"] = { id = "christmas", name = "圣诞节", label = "圣诞节 · 雪夜松灯" },
}

local PALETTES = {
  new_year   = { "#F6D58E", "#E87A64", "#FFF4D6", "#9ECAE1" },
  valentines = { "#F4A7B9", "#FFD6E0", "#F5D08A", "#D97592" },
  labor_day  = { "#F6DC8C", "#FFEFC2", "#A9D18E", "#E6B86A" },
  halloween  = { "#E67E22", "#F39C12", "#FFE680", "#4A7A3A", "#2C1D16" },
  christmas  = { "#2D5A3C", "#1F422B", "#6B4423", "#FFD966", "#E05A47", "#7FB3D5" },
}

---Match an ISO date string ("YYYY-MM-DD") against international holidays.
---@param iso string
---@return { id: string, name: string, label: string }|nil
function M.match(iso)
  if type(iso) ~= "string" then
    return nil
  end
  local md = iso:match("^%d%d%d%d%-(%d%d%-%d%d)$")
  return md and M.holidays[md] or nil
end

---@param id string
---@return string[]
function M.palette(id)
  return PALETTES[id] or {}
end

local function put(out, width, height, x, y, color_idx)
  if x >= 0 and x < width and y >= 0 and y < height then
    out[y * width + x] = color_idx
  end
end

local function draw_pumpkin(out, width, height, cx, base_y, offset, blink)
  -- Stem (green = 4)
  put(out, width, height, cx, base_y - 5, offset + 4)
  put(out, width, height, cx + 1, base_y - 5, offset + 4)
  -- Rounded body (orange = 1, highlight = 2)
  for dy = -4, 0 do
    local half = (dy == -4 or dy == 0) and 2 or 3
    for dx = -half, half do
      local c = (dx == 0 or dx == -1) and (offset + 2) or (offset + 1)
      put(out, width, height, cx + dx, base_y + dy, c)
    end
  end
  -- Glowing eyes & smile (glow = 3, dark = 5)
  local eye = blink and (offset + 3) or (offset + 2)
  put(out, width, height, cx - 1, base_y - 3, eye)
  put(out, width, height, cx + 1, base_y - 3, eye)
  put(out, width, height, cx - 1, base_y - 1, eye)
  put(out, width, height, cx, base_y - 1, eye)
  put(out, width, height, cx + 1, base_y - 1, eye)
end

local function draw_tree(out, width, height, cx, base_y, offset, phase)
  -- Trunk (brown = 3)
  for dy = -1, 0 do
    put(out, width, height, cx, base_y + dy, offset + 3)
    put(out, width, height, cx - 1, base_y + dy, offset + 3)
  end
  -- Layered pine canopy (green = 1, shadow = 2)
  local layers = {
    { y = -2, half = 5 }, { y = -3, half = 4 }, { y = -4, half = 3 },
    { y = -5, half = 4 }, { y = -6, half = 3 }, { y = -7, half = 2 },
    { y = -8, half = 3 }, { y = -9, half = 2 }, { y = -10, half = 1 },
    { y = -11, half = 0 },
  }
  for _, row in ipairs(layers) do
    for dx = -row.half, row.half do
      local c = (dx > 0) and (offset + 2) or (offset + 1)
      put(out, width, height, cx + dx, base_y + row.y, c)
    end
  end
  -- Top star (gold = 4)
  put(out, width, height, cx, base_y - 12, offset + 4)
  -- Twinkling ornaments (gold=4, red=5, ice-blue=6)
  local ornaments = {
    { -2, -3, 5 }, { 2, -3, 4 }, { 0, -5, 6 },
    { -2, -6, 4 }, { 1, -6, 5 }, { -1, -8, 6 }, { 1, -9, 4 },
  }
  for i, o in ipairs(ornaments) do
    local c = ((i + phase) % 3 == 0) and (offset + 4) or (offset + o[3])
    put(out, width, height, cx + o[1], base_y + o[2], c)
  end
end

local function draw_sparkles(out, width, height, offset, count, colors, phase, y_max_ratio)
  local max_y = math.max(4, math.floor(height * (y_max_ratio or 0.55)))
  for i = 1, count do
    local x = (i * 29 + phase * ((i % 2 == 0) and 1 or 0)) % width
    local y = (i * 13 + (phase % 3)) % max_y
    local c = offset + colors[((i + phase) % #colors) + 1]
    put(out, width, height, x, y, c)
  end
end

---Render optional lightweight pixel foreground for an international holiday.
---@param id string|nil
---@param time number|nil
---@param width integer
---@param height integer  pixel height (rows * 2)
---@param offset integer  palette base offset
---@return table<integer, integer>
function M.frame(id, time, width, height, offset)
  local out = {}
  if not id or not PALETTES[id] or width < 24 or height < 16 then
    return out
  end
  local phase = math.floor((time or 0) * 2)
  local base_y = height - 2

  if id == "christmas" then
    draw_tree(out, width, height, math.floor(width * 0.14), base_y, offset, phase)
    draw_tree(out, width, height, math.floor(width * 0.86), base_y, offset, phase + 1)
    draw_sparkles(out, width, height, offset, 12, { 4, 6 }, phase, 0.45)
  elseif id == "halloween" then
    local blink = (phase % 4) ~= 0
    draw_pumpkin(out, width, height, math.floor(width * 0.14), base_y, offset, blink)
    draw_pumpkin(out, width, height, math.floor(width * 0.86), base_y, offset, not blink)
    draw_sparkles(out, width, height, offset, 10, { 2, 3 }, phase, 0.45)
  elseif id == "new_year" then
    -- Subtle firework bursts in upper sky
    local centers = {
      { math.floor(width * 0.18), math.floor(height * 0.20) },
      { math.floor(width * 0.82), math.floor(height * 0.24) },
    }
    local r = (phase % 3) + 2
    for idx, c in ipairs(centers) do
      local col = offset + ((idx + phase) % 3) + 1
      put(out, width, height, c[1], c[2], offset + 3)
      put(out, width, height, c[1] - r, c[2], col)
      put(out, width, height, c[1] + r, c[2], col)
      put(out, width, height, c[1], c[2] - r, col)
      put(out, width, height, c[1], c[2] + r, col)
      put(out, width, height, c[1] - (r - 1), c[2] - (r - 1), col)
      put(out, width, height, c[1] + (r - 1), c[2] + (r - 1), col)
    end
    draw_sparkles(out, width, height, offset, 10, { 1, 2, 3, 4 }, phase, 0.40)
  elseif id == "valentines" then
    draw_sparkles(out, width, height, offset, 14, { 1, 2, 3, 4 }, phase, 0.50)
  elseif id == "labor_day" then
    draw_sparkles(out, width, height, offset, 12, { 1, 2, 3, 4 }, phase, 0.45)
  end

  return out
end

return M
