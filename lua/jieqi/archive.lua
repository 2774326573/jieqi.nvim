-- Store completed entries locally. Never run the SQLite CLI on the redraw path.
local M = {}
local search = require("jieqi.history_query")
local categories = require("jieqi.category")
local schema = [[
CREATE TABLE IF NOT EXISTS completed (
  id TEXT PRIMARY KEY NOT NULL,
  completed_on TEXT NOT NULL,
  completed_at INTEGER,
  kind TEXT NOT NULL,
  body TEXT NOT NULL,
  important INTEGER NOT NULL,
  payload TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS by_day ON completed(completed_on DESC, completed_at DESC);
]]
local function path()
  return vim.fn.stdpath("state") .. "/jieqi/history.sqlite3"
end

local function run(sql, callback)
  local sqlite = vim.env.NVIM_SQLITE
  if not sqlite or vim.fn.executable(sqlite) ~= 1 then
    sqlite = vim.fn.stdpath("config") .. "/bin/sqlite3.exe"
    if vim.fn.executable(sqlite) ~= 1 then sqlite = vim.fn.exepath("sqlite3") end
  end
  if sqlite == "" then return callback(nil, "找不到 sqlite3") end
  local null = vim.fn.has("win32") == 1 and "NUL" or "/dev/null"
  local argv = { sqlite, "-batch", "-bail", "-json", "-init", null, path() }
  local ok, err = pcall(vim.system, argv, {
    stdin = ".timeout 3000\n" .. sql .. "\n", text = true, timeout = 12000,
  }, vim.schedule_wrap(function(res)
    if res.code ~= 0 then return callback(nil, res.stderr or "SQLite 操作失败") end
    callback(res.stdout or "")
  end))
  if not ok then callback(nil, tostring(err)) end
end

function M.store(items, callback)
  local ok, err = pcall(vim.fn.mkdir, vim.fs.dirname(path()), "p", 448)
  if not ok then return callback(nil, err) end
  -- One JSON value over stdin keeps the task text out of shell and CLI arguments.
  local json = vim.json.encode(items):gsub("'", "''")
  run("BEGIN IMMEDIATE;\n" .. schema .. [[
INSERT INTO completed (id,completed_on,completed_at,kind,body,important,payload)
SELECT value->>'completion_id', value->>'completed_on', value->>'completed_at',
       value->>'kind', value->>'text', coalesce(value->>'important', 0), value
FROM json_each(']] .. json .. [[') WHERE true
ON CONFLICT(id) DO UPDATE SET important=excluded.important, payload=excluded.payload;
COMMIT;
]], callback)
end

local function delete_record(id, callback)
  local quoted = id:gsub("'", "''")
  run("DELETE FROM completed WHERE id='" .. quoted .. "' RETURNING 1;", function(result, err)
    if not result then return callback(nil, err) end
    if vim.trim(result) == "" then return callback(nil, "记录已变更，请重新查看") end
    callback(true)
  end)
end

local function rows_for(sql, callback)
  if not vim.uv.fs_stat(path()) then return callback({}) end
  run(sql, function(out, err)
    if not out then return callback(nil, err) end
    if vim.trim(out) == "" then return callback({}) end
    local ok, rows = pcall(vim.json.decode, out)
    if not ok then return callback(nil, "无法解析历史记录") end
    callback(rows)
  end)
end

local function categorize(id, value, callback)
  local payload = value and ("json_set(payload,'$.category'," .. search.quote(value) .. ")")
    or "json_remove(payload,'$.category')"
  run("UPDATE completed SET payload=" .. payload .. " WHERE id=" .. search.quote(id) .. " RETURNING 1;",
    function(out, err)
      if not out then return callback(nil, err) end
      if vim.trim(out) == "" then return callback(nil, "当前记录已不存在") end
      callback(true)
    end)
end

local limit = 50
function M.query(input, offset, callback)
  local where, err = search.where(input)
  if not where then return callback(nil, err) end
  local fields = "id,completed_on,kind,body,important," .. search.category .. " AS category,count(*) OVER() AS total"
  rows_for("SELECT " .. fields .. " FROM completed" .. where
    .. (" ORDER BY completed_on DESC,completed_at DESC,rowid DESC LIMIT %d OFFSET %d;"):format(limit+1, offset), callback)
end

function M.open(input)
  local parent, parent_buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  input = vim.trim(input or "")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local width = math.max(1, math.min(86, vim.o.columns - 6))
  local height = math.max(1, math.min(26, vim.o.lines - 6))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", border = "rounded", style = "minimal", title = " 节序 · 完成记录 ",
    width = width, height = height, row = math.max(0, math.floor((vim.o.lines-height)/2)-1),
    col = math.max(0, math.floor((vim.o.columns-width)/2)-1), zindex = 90,
  })
  vim.wo[win].wrap = true
  local offset, more, busy, entries = 0, false, false, {}
  local function draw(lines)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_win_set_cursor(win, {1,0})
  end
  local function load(start, cursor)
    if busy then return end
    busy, entries = true, {}
    draw({"  读取中…"})
    M.query(input, start, function(rows, err)
      if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then return end
      busy = false
      if not rows then return draw({"  " .. tostring(err):gsub("[\r\n]+"," "), "  / 修改查询    R 清空条件    q 返回"}) end
      if #rows == 0 and start > 0 then return load(start - limit) end
      offset, more = start, #rows > limit
      local lines = {
        ("  %s · 共 %d 项 · 第 %d 页"):format(input ~= "" and input or "全部归档", rows[1] and rows[1].total or 0, 1+start/limit),
        "  / 查询    F 筛选分类    c 修改分类    R 清空条件",
        "  [ 上页    ] 下页        d 永久删除    q 返回",
      }
      if #rows == 0 then
        vim.list_extend(lines, {"", "  暂无匹配的归档记录", "  查询示例  2026-12 #工作/Qt 修复"})
      end
      local last
      for i = 1, math.min(limit, #rows) do
        local row = rows[i]
        if last ~= row.completed_on then
          last = row.completed_on
          vim.list_extend(lines, {"", "  " .. last})
        end
        lines[#lines+1] = ("  %s %s  #%s  %s"):format(row.important == 1 and "★" or "·",
          row.kind == "task" and "任务" or "待办", row.category, row.body)
        entries[#lines] = row
      end
      draw(lines)
      if cursor then vim.api.nvim_win_set_cursor(win, {math.min(cursor, #lines),0}) end
    end)
  end
  local function map(key, fn) vim.keymap.set("n", key, fn, { buffer = buf, silent = true }) end
  local function close()
    vim.api.nvim_win_close(win, true)
    if vim.api.nvim_win_is_valid(parent) and vim.api.nvim_win_get_buf(parent) == parent_buf then
      vim.api.nvim_set_current_win(parent)
    end
  end
  for _, key in ipairs({"q","<Esc>"}) do map(key, close) end
  local function alive()
    return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf
  end
  local function filter(value)
    if busy or not alive() then return end
    input = vim.trim(value)
    load(0)
  end
  map("/", function()
    if busy then return end
    require("jieqi.prompt").field("归档查询 · 关键词 #分类 任务/待办 !", input,
      "例  2026-12 #工作/Qt 修复  ·  日期区间用 .. 连接", filter)
  end)
  map("R", function() filter("") end)
  map("F", function()
    if busy then return end
    local rest = search.with_category(input, nil)
    local where, err = search.where(rest)
    if not where then return vim.notify(err, vim.log.levels.WARN) end
    busy = true
    rows_for("SELECT " .. search.category .. " AS category,count(*) AS n FROM completed" .. where
      .. " GROUP BY category;", function(rows, failure)
        busy = false
        if not alive() or vim.api.nvim_get_current_win() ~= win then return end
        if not rows then return vim.notify(failure, vim.log.levels.WARN) end
        categories.choose(rows, function(name) filter(search.with_category(rest, name)) end)
      end)
  end)
  map("c", function()
    if busy then return end
    local cursor = vim.api.nvim_win_get_cursor(win)[1]
    local row = entries[cursor]
    if not row then return vim.notify("请将光标移到完成记录上", vim.log.levels.INFO) end
    categories.edit(row.category ~= categories.none and row.category or nil, function(value)
      if busy or not alive() or entries[cursor] ~= row then return end
      busy = true
      categorize(row.id, value, function(ok, err)
        busy = false
        if not ok then vim.notify(tostring(err), vim.log.levels.WARN, {title="节序"}) end
        if alive() then load(offset, cursor) end
      end)
    end)
  end)
  map("d", function()
    if busy then return end
    local cursor = vim.api.nvim_win_get_cursor(win)[1]
    local row = entries[cursor]
    if not row then return vim.notify("请将光标移到完成记录上", vim.log.levels.INFO) end
    require("jieqi.prompt").confirm("永久删除这条完成记录？此操作不可撤销",
      row.completed_on .. "  " .. row.body, function()
        if busy or entries[cursor] ~= row then return end
        busy = true
        delete_record(row.id, function(ok, err)
          busy = false
          if not ok then vim.notify(tostring(err), vim.log.levels.WARN, {title="节序"}) end
          if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
            load(offset, cursor)
          end
        end)
      end)
  end)
  map("]", function() if more then load(offset+limit) end end)
  map("[", function() if offset > 0 then load(offset-limit) end end)
  load(0)
end
return M
