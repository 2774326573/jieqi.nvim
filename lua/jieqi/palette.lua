local M = {}
M.order = { "night", "paper", "spring_festival", "lantern_festival", "qingming", "dragon_boat",
  "qixi", "mid_autumn", "double_ninth", "winter_solstice" }
M.themes = {
  night          = { "青瓷·墨夜", "dark", "#A9C8B5" },
  paper          = { "宣纸·朱印", "light", "#A53A33" },
  spring_festival= { "朱门迎春", "light", "#A53A33", {"╭─ 福 ─╮"," 春   岁 "," 联   安 "} },
  lantern_festival={ "上元灯市", "dark", "#FFC380", {" ╷   ╷   ╷ ","(灯) (灯) (灯)"," ╵   ╵   ╵ "} },
  qingming       = { "柳岸微雨", "light", "#386946", {"  ╭───╮","  ╎╲  ╎","  · ╲ ·  柳"} },
  dragon_boat    = { "青箬渡水", "light", "#276956", {"   ╱╲   ","  ╱╳╲  "," ≋╱__╲≋ "} },
  qixi           = { "鹊桥星河", "dark", "#C8B8F4", {"✦       ✦","  ╭───╮  ","──╯   ╰──"} },
  mid_autumn     = { "桂影满月", "dark", "#F0D39A", {"   ◯   ·","     ╱✿","  桂╱  ·"} },
  double_ninth   = { "秋山登高", "light", "#9B522A", {"   ☼    ","  ╱╲╱╲  "," ╱ 山 ╲ " } },
  winter_solstice= { "冬至数九", "light", "#943E56", {"   ✿   ","  ╱╲·  "," 梅   数九"} },
}
local bases = {
  dark = { bg="#172422", surface="#233431", wash="#30443F", fg="#E8E3D6", muted="#9BAC9F", ink="#14211F",
    string="#B8CB9E", keyword="#D4B7D5", fn="#A6CDD9", number="#E3B889",
    err="#FF9A99", warn="#F3CF83", info="#9BC6F3", hint="#A7D9B9", ok="#9DDBAB" },
  light = { bg="#F4EFE4", surface="#E9E4D9", wash="#DED8CC", fg="#252522", muted="#605C51", ink="#FFFFFF",
    string="#385B39", keyword="#713E6E", fn="#235383", number="#7A4B28",
    err="#A12128", warn="#7A5000", info="#265C9B", hint="#3F6757", ok="#256339" },
}
function M.apply(id)
  local p = assert(M.themes[id], "Unknown jieqi theme")
  local b,a = bases[p[2]],p[3]
  vim.o.background = p[2]
  vim.cmd("highlight clear")
  vim.g.colors_name = "jieqi-" .. id:gsub("_", "-")
  local set = function(group, spec) vim.api.nvim_set_hl(0, group, spec) end
  local fg = function(group, value) set(group, {fg=value}) end
  local both = function(group, f, bg) set(group, {fg=f,bg=bg}) end
  for _,g in ipairs({"Normal","NormalNC","SignColumn","EndOfBuffer"}) do both(g,b.fg,b.bg) end
  for _,g in ipairs({"NormalFloat","Pmenu","StatusLineNC","TabLine","TabLineFill","WinBarNC"}) do both(g,b.fg,b.surface) end
  for _,g in ipairs({"CursorLine","Visual","CursorColumn","ColorColumn"}) do set(g,{bg=b.wash}) end
  for _,g in ipairs({"StatusLine","TabLineSel","PmenuSel","Search","IncSearch"}) do both(g,b.ink,a) end
  for _,g in ipairs({"CursorLineNr","FloatBorder","WinSeparator","Title","Directory","JieqiArt","JieqiHeading"}) do fg(g,a) end
  for _,g in ipairs({"Comment","LineNr","NonText","Whitespace","Folded","JieqiMuted"}) do fg(g,b.muted) end
  for _,g in ipairs({"Keyword","Statement","Conditional","Repeat","Exception","PreProc","Include","Special"}) do fg(g,b.keyword) end
  for _,g in ipairs({"Function","Identifier","Type","Structure"}) do fg(g,b.fn) end
  fg("String",b.string); fg("Character",b.string); fg("Number",b.number); fg("Constant",b.number); fg("Boolean",b.number)
  fg("ErrorMsg",b.err); fg("WarningMsg",b.warn); fg("MoreMsg",b.ok)
  fg("DiffAdd",b.ok); fg("DiffChange",b.warn); fg("DiffDelete",b.err); fg("DiffText",b.info)
  for name,col in pairs({Error=b.err,Warn=b.warn,Info=b.info,Hint=b.hint,Ok=b.ok}) do
    fg("Diagnostic"..name,col)
    set("DiagnosticUnderline"..name,{undercurl=true,sp=col})
  end
  for g,link in pairs({
    ["@comment"]="Comment",["@keyword"]="Keyword",["@string"]="String",["@number"]="Number",
    ["@function"]="Function",["@type"]="Type",["@constant"]="Constant",["@variable"]="Normal",
    ["@lsp.type.function"]="Function",["@lsp.type.type"]="Type",
    GitSignsAdd="DiffAdd",GitSignsChange="DiffChange",GitSignsDelete="DiffDelete",
  }) do set(g,{link=link}) end
end
return M
