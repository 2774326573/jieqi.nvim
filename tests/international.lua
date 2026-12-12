local intl = require("jieqi.international")
local canvas = require("jieqi.canvas")
local jieqi = require("jieqi")
local welcome = require("jieqi.welcome")

-- 1. Match all 5 international holidays and reject regular dates
assert(intl.match("2026-01-01").id == "new_year")
assert(intl.match("2026-02-14").id == "valentines")
assert(intl.match("2026-05-01").id == "labor_day")
assert(intl.match("2026-10-31").id == "halloween")
assert(intl.match("2026-12-25").id == "christmas")
assert(intl.match("2026-12-12") == nil)

-- 2. Pixel frame generation stays within bounds and uses valid palette indices
for _, id in ipairs({ "new_year", "valentines", "labor_day", "halloween", "christmas" }) do
  local pal = intl.palette(id)
  assert(#pal >= 4, "palette too small for " .. id)
  local w, h = 80, 48
  local offset = 10
  local frame = intl.frame(id, 1.5, w, h, offset)
  local count = 0
  for idx, col in pairs(frame) do
    assert(idx >= 0 and idx < w * h, "pixel index out of bounds for " .. id)
    assert(col > offset and col <= offset + #pal, "palette index out of bounds for " .. id)
    count = count + 1
  end
  assert(count >= 10, "expected visible decoration pixels for " .. id)
end

-- 3. Non-conflicting date (Christmas 2026-12-25) shows international title & draws canvas without error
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
local joined = ""
if header_blocks.header then
  joined = header_blocks.header
else
  for _, b in ipairs(header_blocks) do
    joined = joined .. "\n" .. (b.header or "")
  end
end
assert(joined:find("圣诞节 · 雪夜松灯", 1, true), "Christmas label missing: " .. joined)
local ns = vim.api.nvim_create_namespace("jieqi-intl-test")
canvas.draw(dashboard, "winter", ns, nil, 0.5, nil, nil, "christmas")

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
print("International holidays: 5 dates, pixel frames, opt-out toggle, and traditional-priority overlap passed")
