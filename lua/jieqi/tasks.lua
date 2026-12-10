local M = {}
local uv = vim.uv
local function path() return vim.fn.stdpath("state") .. "/jieqi/tasks.json" end
local function read(file)
  local stat, err, code = uv.fs_stat(file)
  if not stat and code == "ENOENT" then return {} end
  if not stat then return nil,err end
  if stat.type ~= "file" or stat.size > 1048576 then return nil,"清单不是普通文件，或超过 1 MiB" end
  local fd, open_error = uv.fs_open(file,"r",384)
  if not fd then return nil,open_error end
  local raw, read_error = uv.fs_read(fd, stat.size, 0)
  uv.fs_close(fd)
  if not raw then return nil,read_error end
  local ok, value = pcall(vim.json.decode,raw)
  if not ok or type(value) ~= "table" or not vim.islist(value) then return nil,"清单 JSON 损坏，原文件未改动" end
  for _,item in ipairs(value) do
    if type(item) ~= "table" or type(item.text) ~= "string" or item.text:find("[\r\n]")
      or (item.important ~= nil and type(item.important) ~= "boolean") or type(item.done) ~= "boolean" or (item.kind ~= "task" and item.kind ~= "todo") then
      return nil,"清单内容不合法，原文件未改动"
    end
  end
  return value
end
function M.list(file) return read(file or path()) end
local function save(list,file)
  local data = vim.json.encode(list) .. "\n"
  if #data > 1048576 then return nil,"清单超过 1 MiB" end
  local dir = vim.fn.fnamemodify(file,":h")
  local ok, err = pcall(vim.fn.mkdir,dir,"p",448)
  if not ok then return nil,err end
  local fd, temp = uv.fs_mkstemp(dir.."/.jieqi-XXXXXX")
  if not fd then return nil,temp end
  local wrote, write_error = uv.fs_write(fd,data,0)
  local closed, close_error = uv.fs_close(fd)
  if wrote ~= #data or not closed then
    uv.fs_unlink(temp)
    return nil,write_error or close_error or "未完整写入清单"
  end
  local moved, move_error = uv.fs_rename(temp,file)
  if not moved then uv.fs_unlink(temp); return nil,move_error end
  return true
end
function M.add(text,kind,file)
  file = file or path()
  local list,err = read(file)
  if not list then return nil,err end
  text = type(text) == "string" and vim.trim(text) or ""
  if text == "" or #text > 800 or text:find("[\r\n]") then return nil,"请输入一行内容，不超过 800 字节" end
  if kind ~= "task" and kind ~= "todo" then return nil,"未知清单分类" end
  list[#list+1] = { text=text, kind=kind, done=false }
  return save(list,file)
end
local function flip(index,expected,file,field)
  file = file or path()
  local list,err = read(file)
  if not list then return nil,err end
  local item = list[index]
  if not item or not vim.deep_equal(expected,item) then return nil,"清单已变化，请刷新后再试" end
  item[field] = not item[field]
  return save(list,file)
end
function M.toggle(index,expected,file) return flip(index,expected,file,"done") end
function M.pin(index,expected,file) return flip(index,expected,file,"important") end
function M.summary(file)
  local list,err = read(file or path())
  if not list then return nil,err end
  local count, pinned = 0, {}
  for _,item in ipairs(list) do
    if not item.done then
      count=count+1
      if item.important then pinned[#pinned+1]=item.text end
    end
  end
  return {count=count,pinned=pinned}
end
return M
