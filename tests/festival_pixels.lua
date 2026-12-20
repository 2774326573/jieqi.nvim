vim.env.NVIM_OFFLINE="1"
vim.env.XDG_STATE_HOME=vim.fn.tempname().."-festival-preview"
local api=vim.api
local preview=require("jieqi.festival_preview")
local ns=api.nvim_create_namespace("festival-test")
local canvas=require("jieqi.canvas")
local dash={buf=api.nvim_get_current_buf(),win=api.nvim_get_current_win(),lines={}}
local light=require("jieqi.landscape").light("winter","21:00")
local marks=api.nvim_create_namespace("jieqi-canvas")
local function snapshot(buf)
  local frames={}
  for _,m in ipairs(api.nvim_buf_get_extmarks(buf,marks,0,-1,{details=true})) do
    for _,v in ipairs(m[4].virt_text) do frames[#frames+1]=v[1]..v[2] end
  end
  assert(#frames>0)
  return table.concat(frames)
end
for i,id in ipairs(preview.names()) do
  local v={id=id,day=.9,stage="festival",near=1,international=i>8,cue=i==1 and "midnight" or nil}
  local function draw(t,offset)
    canvas.draw(dash,"winter",ns,i<=8 and id or nil,t,light,v,offset)
    return snapshot(dash.buf)
  end
  local a=draw(6,30)
  assert(a==draw(6,30),id.." jittered on a clock redraw")
  assert(a~=draw(6,190),id.." did not vary between openings")
  assert(a~=draw(30,30),id.." stopped after landing")
  assert(draw(nil,1)==draw(nil,11),id.." animated when disabled")
  v.near=.58
  draw(1.0,0)
end
local original=api.nvim_get_current_win()
local win=preview.open("中秋",true)
local buf=api.nvim_win_get_buf(win)
assert(api.nvim_win_get_config(win).title[1][1]:find("中秋"))
local first=snapshot(buf)
assert(vim.wait(700,function() return first~=snapshot(buf) end,20))
local function key(k)
  api.nvim_feedkeys(api.nvim_replace_termcodes(k,true,false,true),"x",false)
end
key("l")
assert(api.nvim_win_get_config(win).title[1][1]:find("重阳"))
key("<Space>")
first=snapshot(buf)
vim.wait(350,function() return false end)
assert(first==snapshot(buf))
key("q")
assert(not api.nvim_buf_is_valid(buf) and api.nvim_get_current_win()==original)
-- With no playback timer, switching must paint the new scene on the first draw.
win=preview.open("中秋",false)
buf=api.nvim_win_get_buf(win)
local function corner()
  local mark=api.nvim_buf_get_extmarks(buf,marks,0,-1,{details=true,limit=1})[1]
  local group=mark[4].virt_text[1][2]
  return api.nvim_get_hl(api.nvim_get_hl_ns({winid=win}),{name=group,link=false}).bg
end
local night=assert(corner())
key("l")
assert(corner()~=night,"disabled preview stayed on the previous scene")
key("q")
print("PASS: 13 live holiday layers, stable redraws, random phases, preview keys and cleanup")
