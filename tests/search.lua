-- Run in an isolated state directory with nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/search.lua
local root = vim.fn.tempname() .. "-search"
vim.env.XDG_STATE_HOME = root
assert(vim.fs.normalize(vim.fn.stdpath("state")):find(vim.fs.normalize(root),1,true))
require("jieqi").setup({editor_themes=false, reminders=false, welcome=false})
local tasks, archive = require("jieqi.tasks"), require("jieqi.archive")
local api = vim.api
local function wait(fn) assert(vim.wait(5000,fn,10),"timeout") end
local function key(k) api.nvim_feedkeys(api.nvim_replace_termcodes(k,true,false,true),"x",false) end
local function contents() return table.concat(api.nvim_buf_get_lines(0,0,-1,false),"\n") end
local function has(s) return contents():find(s,1,true) end
local function go(text)
  for i,l in ipairs(api.nvim_buf_get_lines(0,0,-1,false)) do
    if l:find(text,1,true) then api.nvim_win_set_cursor(0,{i,0}); return end
  end
  error("missing "..text)
end
local function query(filter)
  local rows, err
  archive.query(filter,0,function(r,e) rows,err=r,e end)
  wait(function() return rows or err end)
  return assert(rows,err)
end
local data = {}
for i, spec in ipairs({
  {"2026-12-01","工作/Qt","Qt 修复 O'Brien 100%_","task",true},
  {"2026-12-15","工作/WPF","WPF 修复","todo"},
  {"2026-12-31","工作","周报","task"},
  {"2027-01-01","工作室","修复设备","task"},
  {"2026-11-30",nil,"旧数据","todo"},
}) do
  data[i]={completed_on=spec[1],category=spec[2],text=spec[3],kind=spec[4],important=spec[5],done=true,completion_id="test"..i}
end
local stored
archive.store(data,function(ok,e) stored=assert(ok,e) end)
wait(function() return stored end)
assert(#query("#工作")==3)
assert(#query("#工作/qt 2026-12 任务 ! 修复")==1)
assert(#query("2026-12-01..2026-12-15 修复")==2)
assert(#query("2026-12-15")==1)
assert(#query("#未分类 待办")==1)
assert(#query("O'Brien 100%_")==1)
assert(#query("x' OR 1=1 --")==0)
assert(#query("修复")==3)
assert(#query("任务")==3)
local bad
archive.query("2026-02-30",0,function(_,e) bad=e end)
assert(bad)
vim.ui.input=function(_,cb) cb("#工作/Qt 测试工程") end
vim.cmd.JieqiList()
key("t")
assert(tasks.list()[1].category=="工作/Qt" and tasks.list()[1].text=="测试工程")
vim.ui.input=function(_,cb) cb("个人/学习") end
go("测试工程");key("c")
assert(tasks.list()[1].category=="个人/学习")
go("测试工程");key("<CR>")
assert(tasks.add("保留项目","todo"))
assert(tasks.toggle(2,tasks.list()[2]))
key("r")
vim.ui.select=function(items,_,cb)
  for i,v in ipairs(items) do if v=="个人" then cb(v,i);return end end
  error("missing parent")
end
key("F")
assert(not has("保留项目"))
key("D");key("y")
wait(function() return #tasks.list()==1 end)
assert(tasks.list()[1].text=="保留项目" and #query("#个人/学习")==1)
vim.ui.input=function(_,cb) cb("继承分类") end
key("a")
assert(tasks.list()[2].category=="个人")
key("H");wait(function() return has("测试工程") end)
assert(not has("旧数据"))
key("R");wait(function() return has("旧数据") end)
vim.ui.input=function(_,cb) cb("生活/维修") end
go("旧数据");key("c")
wait(function() return has("#生活/维修") end)
assert(#query("#生活")==1 and #query("#未分类")==0)
vim.ui.input=function(_,cb) cb("#工作 修复 2026-12") end
key("/"); wait(function() return has("共 2 项") end)
assert(has("WPF 修复") and not has("周报"))
vim.ui.select=function(items,opts,cb)
  for i,v in ipairs(items) do
    if v=="工作/WPF" then assert(opts.format_item(v):find("1",1,true)); cb(v,i);return end
  end
  error("missing archive filter")
end
key("F");wait(function() return has("共 1 项") end)
assert(has("WPF 修复") and not has("O'Brien"))
key("q");key("q")
vim.cmd("JieqiHistory 2026-12 #工作/Qt !")
wait(function() return has("O'Brien") end)
assert(not has("WPF 修复"))
print("PASS: hierarchical categories, filtered bulk archive, editing old rows and combined history search")
