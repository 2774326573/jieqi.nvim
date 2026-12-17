-- nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/drop.lua
vim.env.XDG_STATE_HOME=vim.fn.tempname().."-drop"
vim.env.NVIM_OFFLINE="1"
vim.env.NVIM_JIEQI_MOTION="1"
local arrival=require("jieqi.arrival")
local motion=require("jieqi.motion")
for _,id in ipairs({"qingming","double_ninth"}) do
  assert(next(motion.frame(id,1.5,112,70)))
  for _,t in ipairs({5.5,6,12,64}) do
    assert(not next(motion.frame(id,t,112,70)),id.." respawned")
  end
end
local function position(t)
  local left,y=300,-500
  arrival.mascot(t,120,72,function(x,r,c)
    if c=="R" then left=math.min(x,left);y=math.max(r,y) end
  end)
  return left,y
end
assert(position(0)==300,"mascot should start off the left edge")
local points={}
for i=1,150 do
  local x,y=position(i/10)
  if x<300 then
    assert(y>=59 and y<72,"mascot must stay on the ground")
    points[x]=true
  end
end
assert(vim.tbl_count(points)>20,"mascot must walk after entering")
local light=require("jieqi.landscape").light("winter","17:30")
local function plate(id,t)
  local intl=({christmas=true,halloween=true,labor_day=true,valentines=true,new_year=true})[id]
  local lib=require("jieqi."..(intl and "international" or id=="lantern_festival" and "lantern_street" or "festival_close"))
  local view={id=id,day=.73,near=1,stage="festival",actor_time=t,actor_seed=37.72,ambient=0}
  local sample=lib.sample(view,light,nil)
  local out={}
  for i=0,63 do for j=0,119 do out[#out+1]=string.char(sample(j/120,i/64)) end end
  return table.concat(out)
end
for _,id in ipairs({"spring_festival","lantern_festival","qingming","dragon_boat","qixi","mid_autumn","double_ninth","winter_solstice","christmas","halloween","labor_day","valentines","new_year"}) do
  local final=plate(id,5)
  assert(plate(id,.45)~=final,id.." did not arrive")
  assert(plate(id,5)==final,id.." jittered on redraw")
  assert(plate(id,9)~=final or plate(id,12)~=final,id.." stopped moving")
end
local plugin,popup,tasks=require("jieqi"),require("jieqi.popup"),require("jieqi.tasks")
plugin.setup({welcome=false,editor_themes=false,reminders=false,reminder_ms=2500})
local api=vim.api
local edit=api.nvim_get_current_win()
local now=os.time()
assert(tasks.add("临近事项","todo",nil,now+600))
assert(popup.show(plugin.context(),true))
local normal
for _,id in ipairs(api.nvim_list_wins()) do if id~=edit then normal=id end end
local function sync() assert(popup.sync_sticky(plugin.context(),{force_ui=true,now=now})) end
sync()
local sticky=popup.sticky_win()
local function pos(id)
  local cfg=api.nvim_win_get_config(id)
  return cfg.row,cfg.col,cfg.height
end
local a,x=pos(normal)
local b,y=pos(sticky)
assert(a==0 and b==0)
for _=1,14 do
  vim.wait(50,function() return false end)
  sync()
  local next_a,xa=pos(normal)
  local next_b,yb=pos(sticky)
  assert(next_a>=a and next_b>=b and xa==x and yb==y)
  a,b=next_a,next_b
end
assert(a>0 and b>0 and api.nvim_get_current_win()==edit)
local _,_,height=pos(normal)
assert(a+height+2<=b,"reminder windows overlap")
assert(a==pos(normal) and b==pos(sticky))
popup.reset()
vim.g.jieqi_welcome_motion=0
sync()
assert(pos(popup.sticky_win())==b)
popup.reset()
print("PASS: one-shot festival leaves and rain, side entry, 13 holiday scenes and non-overlapping reminder drops")
