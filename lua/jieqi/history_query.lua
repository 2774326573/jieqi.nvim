local M = {}
local dates = require("jieqi.dates")
local categories = require("jieqi.category")
M.category = "coalesce(nullif(json_extract(payload,'$.category'),''),'未分类')"

function M.quote(value)
  return "'" .. value:gsub("'", "''") .. "'"
end

function M.where(input)
  local sql, seen = {}, {}
  if not input or vim.trim(input) == "" then return "" end
  if input:find("%c") or #input > 512 then return nil, "请输入单行查询，最多 512 字节" end
  for token in input:gmatch("%S+") do
    local first,last = token:match("^(%d%d%d%d%-%d%d%-%d%d)%.%.(%d%d%d%d%-%d%d%-%d%d)$")
    local clause, field
    if token:sub(1,1) == "#" then
      local name, err = categories.normalize(token)
      if err or token == "#" then return nil, err or "请在 # 后填写分类" end
      local value = M.quote((name or categories.none):lower())
      clause = "(lower(" .. M.category .. ")=" .. value .. " OR instr(lower(" .. M.category .. ")," .. value .. "||'/')=1)"
      field = "分类"
    elseif token == "!" then
      clause = "important=1"
    elseif token == "任务" or token == "待办" then
      clause = "kind=" .. M.quote(token == "任务" and "task" or "todo")
      field = "类型"
    elseif first then
      if not dates.parse(first) or not dates.parse(last) or first > last then return nil, "请检查起止日期" end
      clause = "completed_on BETWEEN "..M.quote(first).." AND "..M.quote(last)
      field = "日期"
    elseif token:match("^%d%d%d%d%-%d%d$") then
      if not dates.parse(token .. "-01") then return nil, "请输入有效月份 YYYY-MM" end
      clause = "completed_on BETWEEN "..M.quote(token.."-01").." AND "..M.quote(token.."-31")
      field = "日期"
    elseif token:match("^%d%d%d%d%-") then
      if not dates.parse(token) then return nil, "日期示例 2026-12 或 2026-12-01..2026-12-17" end
      clause = "completed_on="..M.quote(token)
      field = "日期"
    else
      local word = token:gsub("^=", "")
      if word == "" then return nil, "请在 = 后输入关键词" end
      clause = "instr(lower(body),lower(" .. M.quote(word) .. "))>0"
    end
    if field and seen[field] then return nil, "请只指定一个"..field end
    if field then seen[field] = true end
    sql[#sql+1] = clause
  end
  return " WHERE " .. table.concat(sql, " AND ")
end

function M.with_category(input, value)
  local terms = {}
  if value then terms[1] = "#" .. value end
  for term in (input or ""):gmatch("%S+") do
    if term:sub(1,1) ~= "#" then terms[#terms+1] = term end
  end
  return table.concat(terms," ")
end
return M
