-- Run through Neovim --headless with the plugin checkout on runtimepath.
local canvas=require("jieqi.canvas")
assert(vim.deep_equal(canvas.ranges(100,""),{{0,100}}))
assert(vim.deep_equal(canvas.ranges(20,"  f   测试"),{{0,2},{3,6},{10,20}}))
assert(vim.deep_equal(canvas.ranges(12," 初一    甲"),{{0,1},{5,9},{11,12}}))
assert(vim.deep_equal(canvas.ranges(4,"   测试"),{{0,3}}))
local b=vim.api.nvim_get_current_buf()
local width,height=vim.api.nvim_win_get_width(0),vim.api.nvim_win_get_height(0)
local lin={ "", "      测试菜单" }
vim.api.nvim_buf_set_lines(b,0,-1,false,lin)
vim.bo[b].modifiable=false
local ns=vim.api.nvim_create_namespace("canvas-test-palette")
local art=vim.api.nvim_create_namespace("jieqi-canvas")
for _,season in ipairs({"spring","summer","autumn","winter"}) do
  local dash={buf=b,win=vim.api.nvim_get_current_win(),lines=vim.api.nvim_buf_get_lines(b,0,2,false),
    row=1,col=6,opts={width=35,pane_gap=4},panes={{}}}
  canvas.draw(dash,season,ns)
  assert(vim.api.nvim_buf_line_count(b)==height)
  assert(vim.api.nvim_buf_get_lines(b,1,2,false)[1]==lin[2] and not vim.bo[b].modifiable)
  local ms=vim.api.nvim_buf_get_extmarks(b,art,0,-1,{details=true})
  assert(#ms>=height)
  local across=false
  for _,mark in ipairs(ms) do
    if mark[2]==1 and mark[4].virt_text_win_col==14 then across=true end
  end
  assert(across,"art shows just after centered CJK text")
  local bottom=ms[#ms]
  assert(bottom[2]==height-1 and bottom[4].virt_text_win_col==0)
  local range=0
  for _,chunk in ipairs(bottom[4].virt_text) do range=range+vim.fn.strdisplaywidth(chunk[1]) end
  assert(range==width)
  vim.bo[b].modifiable=true
  vim.api.nvim_buf_set_lines(b,0,-1,false,lin)
  vim.bo[b].modifiable=false
end
print("Four full-window canvases passed; art fills whitespace while protecting wide-character text")
