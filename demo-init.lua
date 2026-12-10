-- Try without editing init.lua: nvim -u /path/to/jieqi.nvim/demo-init.lua -i NONE
local root = vim.fn.fnamemodify(debug.getinfo(1,"S").source:sub(2),":p:h")
vim.opt.rtp:prepend(root)
vim.o.termguicolors=true
local date = vim.env.JIEQI_DEMO_DATE
require("jieqi").setup({
  date_provider = date and date~="" and function() return date end or nil,
})
