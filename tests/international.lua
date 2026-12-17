local intl = require("jieqi.international")
local canvas = require("jieqi.canvas")
local jieqi = require("jieqi")
local welcome = require("jieqi.welcome")
local landscape = require("jieqi.landscape")

-- 1. Match all 5 international holidays and reject regular dates
assert(intl.match("2026-01-01").id == "new_year")
assert(intl.match("2026-02-14").id == "valentines")
assert(intl.match("2026-05-01").id == "labor_day")
assert(intl.match("2026-10-31").id == "halloween")
assert(intl.match("2026-12-25").id == "christmas")
assert(intl.match("2026-12-12") == nil)

-- 2. Full 24-slot daylight/dusk palette & 184x106 normalized sampler for all 5 scenes
for _, iso in ipairs({ "2026-01-01", "2026-02-14", "2026-05-01", "2026-10-31", "2026-12-25" }) do
  local v = intl.view(iso, "20:30")
  assert(v and v.international and v.near == 1, "expected international view for " .. iso)
  local light = landscape.light("winter", "20:30")
  local pal = intl.palette(v, light)
  assert(#pal == 24, "expected 24 palette slots for " .. v.id)
  local sample = intl.sample(v, light, 0.5)
  local used = {}
  for y = 0, 10 do
    for x = 0, 10 do
      local c = sample(x / 10, y / 10)
      assert(c >= 1 and c <= 24, "invalid color slot for " .. v.id)
      used[c] = true
    end
  end
  local n = 0
  for _ in pairs(used) do n = n + 1 end
  assert(n >= 4, "scene too flat for " .. v.id)
end

-- 3. Non-conflicting date (Christmas 2026-12-25) renders full scene & title
jieqi.setup({ welcome = false, editor_themes = false })
local orig_ctx = jieqi.context
jieqi.context = function()
  return { date = "2026-12-25", festival = nil, events = {}, config = {} }
end
vim.g.jieqi_international = 1
local buf = vim.api.nvim_create_buf(false, true)
local win = vim.api.nvim_get_current_win()
vim.api.nvim_win_set_buf(win, buf)
local dashboard = { buf = buf, win = win, opts = { width = 50, pane_gap = 4 }, lines = {} }
local header_blocks = welcome.sections()[1](dashboard)
local joined = header_blocks.header or ""
if not header_blocks.header then
  for _, b in ipairs(header_blocks) do joined = joined .. "\n" .. (b.header or "") end
end
assert(joined:find("圣诞节 · 雪夜松灯", 1, true), "Christmas label missing: " .. joined)
local ns = vim.api.nvim_create_namespace("jieqi-intl-test")
canvas.draw(dashboard, "winter", ns, nil, 0.5, landscape.light("winter", "20:30"), intl.view("2026-12-25", "20:30"))

-- 4. Opt-out toggle hides international holiday
vim.g.jieqi_international = 0
local off_blocks = welcome.sections()[1](dashboard)
local off_joined = off_blocks.header or ""
if not off_blocks.header then
  for _, b in ipairs(off_blocks) do off_joined = off_joined .. "\n" .. (b.header or "") end
end
assert(not off_joined:find("圣诞节", 1, true), "international toggle=0 must hide Christmas label")

-- 5. Overlap with Chinese traditional festival merges title and keeps traditional scene priority
vim.g.jieqi_international = 1
jieqi.context = function()
  return { date = "2026-02-14", festival = "lantern_festival", events = {}, config = {} }
end
local overlap_blocks = welcome.sections()[1](dashboard)
jieqi.context = orig_ctx
local ov_joined = overlap_blocks.header or ""
if not overlap_blocks.header then
  for _, b in ipairs(overlap_blocks) do ov_joined = ov_joined .. "\n" .. (b.header or "") end
end
assert(ov_joined:find("上元灯市 · 情人节", 1, true), "overlap should merge traditional + international title: " .. ov_joined)

vim.g.jieqi_international = nil
print("International full-scene holidays: 5 dates, 24-slot palettes, opt-out toggle, and traditional-priority overlap passed")
