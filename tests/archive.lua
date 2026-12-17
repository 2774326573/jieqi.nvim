-- Run from the plugin root with nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/archive.lua
vim.env.XDG_STATE_HOME = vim.fn.tempname() .. "-archive"
local jieqi, tasks = require("jieqi"), require("jieqi.tasks")
local day = "2026-12-17"
local function setup()
  jieqi.setup({ date_provider = function() return day end, editor_themes = false, welcome = false, reminders = false })
end
setup()
local function wait(fn) assert(vim.wait(5000, fn, 10), "timed out") end
local function item(i) return assert(tasks.list())[i] end
local function toggle(i) assert(tasks.toggle(i, item(i))) end
local text = "校对 O'Brien 的清单；100% ✓"
assert(tasks.add(text, "task"))
assert(tasks.add(text, "task"))
assert(tasks.add("重要待办", "todo", nil, os.time() + 7200))
assert(tasks.pin(3, item(3)))
toggle(1); toggle(2); toggle(3); toggle(3)
assert(item(1).completed_on == day and item(1).completion_id ~= item(2).completion_id)
assert(not item(3).completed_on and not item(3).completion_id)
jieqi.refresh(true)
assert(#tasks.list() == 3)
local dir = vim.fn.stdpath("state") .. "/jieqi/"
local original = vim.fn.readfile(dir .. "tasks.json")
day = "2026-12-18"
jieqi.refresh()
assert(tasks.add("归档期间新增", "todo"))
wait(function() return #tasks.list() == 2 end)
assert(item(1).important and item(1).due_at and not item(1).done)
assert(item(2).text == "归档期间新增")
local archive = require("jieqi.archive")
local function records(date)
  local rows, failure
  archive.query(date, 0, function(result, err) rows, failure = result, err end)
  wait(function() return rows or failure end)
  return assert(rows, failure)
end
assert(#records("2026-12-18") == 0)
assert(#records("2026-12-17") == 2 and records(nil)[1].body == text)
-- Repeating after a crash between the two writes cannot duplicate history.
vim.fn.writefile(original, dir .. "tasks.json")
setup()
wait(function() return #tasks.list() == 1 end)
assert(#records(nil) == 2)
vim.cmd("JieqiList")
local listwin = vim.api.nvim_get_current_win()
vim.api.nvim_feedkeys("H", "x", false)
local function contents() return table.concat(vim.api.nvim_buf_get_lines(0,0,-1,false),"\n") end
wait(function() return contents():find(text, 1, true) end)
assert(contents():find("2026-12-17",1,true))
vim.api.nvim_feedkeys("q", "x", false)
assert(vim.api.nvim_get_current_win() == listwin)
vim.cmd("JieqiHistory 2026-12-18")
wait(function() return contents():find("暂无",1,true) end)
vim.api.nvim_feedkeys("q", "x", false)
toggle(1)
day = "2026-12-19"
local db = dir .. "history.sqlite3"
assert(vim.uv.fs_rename(db, db .. ".bak"))
vim.fn.writefile({"invalid database"},db)
local warning, old_notify = nil, vim.notify
vim.notify = function(msg) warning = msg end
jieqi.refresh()
wait(function() return warning end)
vim.notify = old_notify
assert(item(1).done and item(1).completed_on == "2026-12-18")
assert(vim.uv.fs_rename(db .. ".bak", db))
jieqi.refresh(true)
wait(function() return #tasks.list() == 0 end)
assert(#records(nil) == 3 and records(nil)[1].important == 1)
-- Pre-upgrade entries stay visible until the first rollover.
vim.fn.writefile({vim.json.encode({{ text = "旧任务", kind = "task", done = true }})}, dir .. "tasks.json")
setup()
assert(item(1).completed_on == day)
day = "2026-12-20"
jieqi.refresh()
wait(function() return #tasks.list() == 0 end)
assert(records("2026-12-19")[1].body == "旧任务")
local many = {}
for i=1,52 do
  many[i] = {text="任务 "..i,kind="todo",done=true,completed_on=day,completion_id="case-"..i,completed_at=i}
end
vim.fn.writefile({vim.json.encode(many)}, dir .. "tasks.json")
day = "2026-12-21"
jieqi.refresh()
wait(function() return #tasks.list() == 0 end)
vim.cmd("JieqiHistory 2026-12-20")
wait(function() return contents():find("任务 52",1,true) end)
vim.api.nvim_feedkeys("]", "x", false)
wait(function() return contents():find("第 2 页",1,true) end)
assert(contents():find("任务 1",1,true))
vim.api.nvim_feedkeys("[", "x", false)
wait(function() return contents():find("第 1 页",1,true) end)
print("PASS: daily archive, duplicate titles, undo, concurrent edits, retry, database error and history views")
