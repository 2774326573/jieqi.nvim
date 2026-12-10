local M={}
local function path(name) return vim.fn.stdpath("state").."/jieqi/"..name..".json" end
function M.read(name)
  local file=path(name)
  local size=vim.fn.getfsize(file)
  if size<1 or size>8192 then return nil end
  local ok,data=pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(file),"\n")) end)
  if ok and type(data)=="table" then return data end
end
function M.write(name,obj)
  local file=path(name)
  local dir=vim.fn.fnamemodify(file,":h")
  if not pcall(vim.fn.mkdir,dir,"p",448) then return nil,"无法创建设置目录" end
  local fd,temp=vim.uv.fs_mkstemp(dir.."/.jieqi-XXXXXX")
  if not fd then return nil,temp end
  local data=vim.json.encode(obj).."\n"
  local n,err=vim.uv.fs_write(fd,data,0)
  local closed,err2=vim.uv.fs_close(fd)
  if n~=#data or not closed then vim.uv.fs_unlink(temp);return nil,err or err2 end
  local ok,move=vim.uv.fs_rename(temp,file)
  if not ok then vim.uv.fs_unlink(temp);return nil,move end
  return true
end
return M
