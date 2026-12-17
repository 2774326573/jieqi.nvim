-- nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/delete.lua
local root = vim.fn.tempname() .. "-delete"
vim.env.XDG_STATE_HOME = root
assert(vim.fs.normalize(vim.fn.stdpath("state")):find(vim.fs.normalize(root), 1, true))
local tasks, archive = require("jieqi.tasks"), require("jieqi.archive")
require("jieqi").setup({editor_themes=false, reminders=false, welcome=false})
local api = vim.api
local function key(k)
  api.nvim_feedkeys(api.nvim_replace_termcodes(k,true,false,true), "x", false)
end
local function go(text)
  for i,l in ipairs(api.nvim_buf_get_lines(0,0,-1,false)) do
    if l:find(text,1,true) then api.nvim_win_set_cursor(0,{i,0}); return i end
  end
  error("missing "..text)
end
local function wait(fn) assert(vim.wait(5000,fn,10),"timeout") end
local function contents() return table.concat(api.nvim_buf_get_lines(0,0,-1,false),"\n") end
local function records(offset)
  local rows
  archive.query(nil, offset or 0, function(r,e) rows=assert(r,e) end)
  wait(function() return rows end)
  return rows
end
assert(tasks.add("测试任务","task"))
assert(tasks.add("重要待办","todo"))
assert(tasks.pin(2,tasks.list()[2]))
vim.cmd.JieqiList()
local list = api.nvim_get_current_win()
go("测试任务");key("d")
assert(api.nvim_get_current_win() ~= list, "expected confirmation")
key("<Esc>");assert(#tasks.list()==2)
go("测试任务");key("d");key("y")
assert(#tasks.list()==1 and tasks.list()[1].important)
for _=1,2 do
  assert(tasks.add("同名 O'Brien","task"))
  local items=tasks.list()
  assert(tasks.toggle(#items, items[#items]))
end
key("r");key("D");key("n")
assert(#tasks.list()==3 and #records()==0)
key("D")
assert(tasks.add("确认时新增","todo"))
local notify=vim.notify
vim.notify=function() end
key("y")
vim.notify=notify
assert(#tasks.list()==4 and #records()==0)
key("D");key("y")
wait(function() return #tasks.list()==2 end)
local before=records()
assert(#before==2 and tasks.list()[1].important and not tasks.list()[2].done)
key("H");wait(function() return contents():find("同名",1,true) end)
go("同名");key("d");key("<CR>");assert(#records()==2)
go("同名");key("d");key("y")
wait(function() return select(2, contents():gsub("同名",""))==1 end)
assert(#records()==1 and records()[1].id==before[2].id)
go("同名");key("d");key("y")
wait(function() return contents():find("暂无",1,true) end)
assert(#records()==0)
key("q");assert(api.nvim_get_current_win()==list)
local many = {}
for i=1,51 do
  many[i] = {text="记录 "..i,kind="todo",done=true,completed_on="2026-12-17",completion_id="case-' "..i,completed_at=i}
end
local stored
archive.store(many, function(ok,err) stored=assert(ok,err) end)
wait(function() return stored end)
key("H");wait(function() return contents():find("记录 51",1,true) end)
key("]");wait(function() return contents():find("第 2 页",1,true) end)
go("记录 1");key("d");key("y")
wait(function() return contents():find("第 1 页",1,true) end)
assert(#records()==50)
print("PASS: delete and cancel, stale prompt, archive completed, exact history row, pagination")
