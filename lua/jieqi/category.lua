-- One optional path per item. A parent includes descendants on segment boundaries.
local M = { none = "未分类" }

function M.normalize(raw)
  local value = vim.trim(raw or ""):gsub("^#", "")
  if value == "" or value == M.none then return nil end
  if value:find("[%s%c#]") or value:find("^/") or value:find("/$") or value:find("//")
      or vim.fn.strchars(value) > 48 then
    return nil, "分类最多 48 个字符，用 / 分层，不含空格或 #"
  end
  return value
end

function M.matches(category, filter)
  if not filter then return true end
  local value = (category or M.none):lower()
  filter = filter:lower()
  return value == filter or vim.startswith(value, filter .. "/")
end

function M.choose(items, callback)
  local counts, names, total = {}, {}, 0
  for _, item in ipairs(items) do
    local prefix, count = "", item.n or 1
    total = total + count
    for part in (item.category or M.none):gmatch("[^/]+") do
      prefix = prefix == "" and part or (prefix .. "/" .. part)
      if not counts[prefix] then names[#names+1] = prefix end
      counts[prefix] = (counts[prefix] or 0) + count
    end
  end
  table.sort(names)
  table.insert(names, 1, "")
  counts[""] = total
  vim.ui.select(names, {
    prompt = "节序 · 选择分类",
    format_item = function(value)
      return ("%s  ·  %d"):format(value == "" and "全部分类" or "#" .. value, counts[value])
    end,
  }, function(value)
    if value ~= nil then callback(value ~= "" and value or nil) end
  end)
end

function M.edit(category, callback)
  require("jieqi.prompt").field("分类 · 例如 工作/Qt", category or "", "留空移回未分类", function(raw)
    local value, err = M.normalize(raw)
    if err then return vim.notify(err, vim.log.levels.WARN) end
    callback(value)
  end)
end
return M
