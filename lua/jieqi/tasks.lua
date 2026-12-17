local M = {}
local uv = vim.uv
local categories = require("jieqi.category")
local function path() return vim.fn.stdpath("state") .. "/jieqi/tasks.json" end

function M.define_highlights()
  vim.api.nvim_set_hl(0, "JieqiTimerBlue", { fg = "#61AFEF", default = true })
  vim.api.nvim_set_hl(0, "JieqiTimerYellow", { fg = "#E5C07B", default = true })
  vim.api.nvim_set_hl(0, "JieqiTimerRed", { fg = "#E06C75", default = true })
  vim.api.nvim_set_hl(0, "JieqiTimerOrangeRed", { fg = "#FF5722", bold = true, default = true })
end

local function read(file)
  local stat, err, code = uv.fs_stat(file)
  if not stat and code == "ENOENT" then return {} end
  if not stat then return nil, err end
  if stat.type ~= "file" or stat.size > 1048576 then return nil, "清单不是普通文件，或超过 1 MiB" end
  local fd, open_error = uv.fs_open(file, "r", 384)
  if not fd then return nil, open_error end
  local raw, read_error = uv.fs_read(fd, stat.size, 0)
  uv.fs_close(fd)
  if not raw then return nil, read_error end
  local ok, value = pcall(vim.json.decode, raw)
  if not ok or type(value) ~= "table" or not vim.islist(value) then return nil, "清单 JSON 损坏，原文件未改动" end
  for _, item in ipairs(value) do
    if type(item) ~= "table" then return nil, "清单内容不合法，原文件未改动" end
    if item.category ~= nil and type(item.category) ~= "string" then return nil, "分类格式错误" end
    local due_ok = item.due_at == nil or (type(item.due_at) == "number" and item.due_at % 1 == 0 and item.due_at > 0)
    local notif_ok = item.notified == nil or type(item.notified) == "boolean"
    if type(item.text) ~= "string" or item.text:find("[\r\n]")
      or (item.important ~= nil and type(item.important) ~= "boolean") or type(item.done) ~= "boolean"
      or (item.kind ~= "task" and item.kind ~= "todo") or not due_ok or not notif_ok then
      return nil, "清单内容不合法，原文件未改动"
    end
  end
  return value
end

local function save(list, file)
  file = file or path()
  local data = vim.json.encode(list) .. "\n"
  if #data > 1048576 then return nil, "清单超过 1 MiB" end
  local dir = vim.fn.fnamemodify(file, ":h")
  local ok, err = pcall(vim.fn.mkdir, dir, "p", 448)
  if not ok then return nil, err end
  local temp = ("%s.%d.%d.tmp"):format(file, vim.fn.getpid(), uv.hrtime())
  local fd, open_error = uv.fs_open(temp, "w", 384)
  if not fd then return nil, open_error end
  local written, write_error = uv.fs_write(fd, data, 0)
  local closed, close_error = uv.fs_close(fd)
  if not written or written < #data or not closed then
    uv.fs_unlink(temp)
    return nil, write_error or close_error or "未完整写入清单"
  end
  local moved, move_error = uv.fs_rename(temp, file)
  if not moved then uv.fs_unlink(temp); return nil, move_error end
  return list
end

function M.parse_due(input, now)
  local raw = vim.trim(tostring(input or ""))
  if raw == "" then return nil, nil end
  now = now or os.time()

  -- HH:MM 时刻格式（若今天已过则顺延到明天）
  local hh, mm = raw:match("^(%d%d?):(%d%d)$")
  if hh and mm then
    local h, m = tonumber(hh), tonumber(mm)
    if h >= 0 and h <= 23 and m >= 0 and m <= 59 then
      local t = os.date("*t", now)
      t.hour, t.min, t.sec = h, m, 0
      local target = os.time(t)
      if target <= now then target = target + 86400 end
      return target, nil
    end
    return nil, "时刻应为 00:00–23:59"
  end

  -- 小时格式：如 1h / 1.5h / 2小时
  local hours = raw:match("^(%d+%.?%d*)%s*[hH]$") or raw:match("^(%d+%.?%d*)%s*小时$")
  if hours then
    local val = tonumber(hours)
    if val and val > 0 and val <= 168 then
      return now + math.floor(val * 3600 + 0.5), nil
    end
    return nil, "小时数需在 0–168 之间"
  end

  -- 分钟格式：如 30 / 30m / 30min / 30分
  local mins = raw:match("^(%d+)%s*[mM]?$")
    or raw:match("^(%d+)%s*[mM][iI][nN]$")
    or raw:match("^(%d+)%s*分钟?$")
  if mins then
    local val = tonumber(mins)
    if val and val > 0 and val <= 10080 then
      return now + val * 60, nil
    end
    return nil, "分钟数需为 1–10080 的整数"
  end

  return nil, "请输入分钟数（如 30）、小时（如 1.5h）或时刻（如 15:30）"
end

function M.timer_info(item, now)
  if not item or item.done or not item.due_at then return nil end
  now = now or os.time()
  local rem = item.due_at - now
  local level, hl
  if rem > 20 * 60 then
    level, hl = "blue", "JieqiTimerBlue"
  elseif rem > 10 * 60 then
    level, hl = "yellow", "JieqiTimerYellow"
  elseif rem > 5 * 60 then
    level, hl = "red", "JieqiTimerRed"
  else
    level, hl = "urgent", "JieqiTimerOrangeRed"
  end

  local label
  if rem <= 0 then
    local over = math.floor((-rem) / 60)
    label = over > 0 and ("已超时 %dm"):format(over) or "已到期"
  elseif rem < 60 then
    label = "剩 <1m"
  else
    local total_min = math.ceil(rem / 60)
    if total_min >= 60 then
      local h, m = math.floor(total_min / 60), total_min % 60
      label = m > 0 and ("剩 %dh%dm"):format(h, m) or ("剩 %dh"):format(h)
    else
      label = ("剩 %dm"):format(total_min)
    end
  end

  return {
    remaining = rem,
    overdue = rem <= 0,
    level = level,
    hl = hl,
    label = label,
  }
end

function M.list(file) return read(file or path()) end

function M.add(text, kind, file, due_at, default_category)
  file = file or path()
  text = vim.trim(tostring(text or ""))
  if text == "" or #text > 800 or text:find("[\r\n]") then return nil, "请输入一行内容，不超过 800 字节" end
  if kind ~= "task" and kind ~= "todo" then return nil, "未知清单分类" end
  if due_at ~= nil and (type(due_at) ~= "number" or due_at % 1 ~= 0 or due_at <= 0) then
    return nil, "无效的计时时间戳"
  end
  local list, err = read(file)
  if not list then return nil, err end
  local name, body = text:match("^#([^%s]+)%s+(.+)$")
  local category, invalid = categories.normalize(name or default_category)
  if invalid then return nil, invalid end
  local entry = { text = body or text, category = category, kind = kind, done = false }
  if due_at then
    entry.due_at = due_at
    entry.notified = false
  end
  list[#list + 1] = entry
  return save(list, file)
end

local function stamp(item, day)
  item.completed_on = day
  item.completed_at = os.time()
  item.completion_id = vim.fn.sha256(("%s:%s:%s:%s"):format(
    vim.fn.getpid(), uv.hrtime(), item.completed_at, item.text))
end

local archiving = false
local changed = "清单已变化，请刷新后再试"
function M.delete(index, snapshot)
  if archiving then return nil, "正在归档，请稍后再试" end
  local list, err = read(path())
  if not list then return nil, err end
  if not list[index] or not vim.deep_equal(list, snapshot) then return nil, changed end
  table.remove(list, index)
  return save(list)
end

local function archive(day, callback, snapshot, category)
  if archiving then
    if snapshot then callback(nil, "正在归档，请稍后再试") end
    return
  end
  local file = path()
  local list, err = read(file)
  if not list then return callback(nil, err) end
  if snapshot and not vim.deep_equal(list, snapshot) then return callback(nil, changed) end
  local pending, by_id, migrated, seen = {}, {}, false, {}
  for _, item in ipairs(list) do
    if item.done then
      -- Older versions did not record a completion date. Keep these visible for today.
      if not item.completion_id or not item.completed_on then
        stamp(item, day)
        migrated = true
      end
      if not require("jieqi.dates").parse(item.completed_on) or type(item.completion_id) ~= "string"
        or item.completion_id == "" or seen[item.completion_id] then
        return callback(nil, "完成日期或编号异常")
      end
      seen[item.completion_id] = true
      if (snapshot and categories.matches(item.category, category)) or (not snapshot and item.completed_on < day) then
        pending[#pending+1] = item
        by_id[item.completion_id] = item
      end
    end
  end
  if migrated then
    local saved, failure = save(list, file)
    if not saved then return callback(nil, failure) end
  end
  if #pending == 0 then return callback(0) end
  archiving = true
  require("jieqi.archive").store(pending, function(result, failure)
    archiving = false
    if not result then return callback(nil, failure) end
    -- Re-read after COMMIT so edits made during the asynchronous write survive.
    local current, read_error = read(file)
    if not current then return callback(nil, read_error) end
    local keep = {}
    for _, item in ipairs(current) do
      if not vim.deep_equal(by_id[item.completion_id], item) then keep[#keep+1] = item end
    end
    local removed = #current - #keep
    if removed > 0 then
      local saved, save_error = save(keep, file)
      if not saved then return callback(nil, save_error) end
    end
    callback(removed)
  end)
end

function M.archive_before(day, callback)
  archive(day, callback)
end

function M.clear_completed(snapshot, callback, category)
  archive(require("jieqi").current_date(), callback, snapshot, category)
end

function M.categorize(index, snapshot, category)
  local list, err = read(path())
  if not list then return nil, err end
  if not list[index] or not vim.deep_equal(list, snapshot) then return nil, changed end
  local value, invalid = categories.normalize(category)
  if invalid then return nil, invalid end
  list[index].category = value
  return save(list)
end

local function flip(index, expected, file, field)
  file = file or path()
  local list, err = read(file)
  if not list then return nil, err end
  local item = list[index]
  if not item or not vim.deep_equal(expected, item) then return nil, "清单已变化，请刷新后再试" end
  item[field] = not item[field]
  if field == "done" then
    if item.done then
      stamp(item, require("jieqi").current_date())
    else
      item.completed_on, item.completed_at, item.completion_id = nil, nil, nil
    end
  end
  return save(list, file)
end

function M.toggle(index, expected, file) return flip(index, expected, file, "done") end
function M.pin(index, expected, file) return flip(index, expected, file, "important") end

function M.set_due(index, expected, due_at, file)
  file = file or path()
  if due_at ~= nil and (type(due_at) ~= "number" or due_at % 1 ~= 0 or due_at <= 0) then
    return nil, "无效的计时时间戳"
  end
  local list, err = read(file)
  if not list then return nil, err end
  local item = list[index]
  if not item or not vim.deep_equal(expected, item) then return nil, "清单已变化，请刷新后再试" end
  item.due_at = due_at
  item.notified = due_at and false or nil
  return save(list, file)
end

function M.check_due(now, file)
  file = file or path()
  now = now or os.time()
  local list, err = read(file)
  if not list then return nil, err end
  local due = {}
  local changed = false
  for _, item in ipairs(list) do
    if not item.done and item.due_at and item.due_at <= now and not item.notified then
      item.notified = true
      changed = true
      due[#due + 1] = item
    end
  end
  if changed then
    local ok, save_err = save(list, file)
    if not ok then return nil, save_err end
  end
  return due
end

function M.summary(file, now)
  local list, err = read(file or path())
  if not list then return nil, err end
  now = now or os.time()
  local count, pinned, items = 0, {}, {}
  local regular = {}
  for idx, item in ipairs(list) do
    if not item.done then
      count = count + 1
      local entry = {
        index = idx,
        raw = vim.deepcopy(item),
        text = item.text,
        kind = item.kind,
        important = item.important == true,
        due_at = item.due_at,
        timer = M.timer_info(item, now),
      }
      if item.important then
        pinned[#pinned + 1] = item.text
        items[#items + 1] = entry
      else
        regular[#regular + 1] = entry
      end
    end
  end
  for _, entry in ipairs(regular) do items[#items + 1] = entry end
  return { count = count, pinned = pinned, items = items }
end

function M.urgent_items(summary, threshold_sec)
  threshold_sec = threshold_sec or (20 * 60)
  local out = {}
  if not summary or not summary.items then return out end
  for _, item in ipairs(summary.items) do
    if item.timer and item.timer.remaining <= threshold_sec then
      out[#out + 1] = item
    end
  end
  return out
end

return M
