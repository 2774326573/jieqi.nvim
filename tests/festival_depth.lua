local path=require("jieqi.scene_path")
local a,b={.18,.69,.14},{.35,.92,.29}
local x0,y0,h0=path.track(nil,a,b,7)
assert(x0==a[1] and y0==a[2] and h0==a[3])
local x1,y1,h1,dir1,moving=path.track(2,a,b,7)
local x2,y2,h2,dir2=path.track(12,a,b,7)
assert(x1>a[1] and y1>a[2] and h1>a[3] and dir1==1 and moving==1)
assert(math.abs(x1-x2)+math.abs(y1-y2)+math.abs(h1-h2)<1e-10 and dir2==-1)
local function commands(pose,t,dir)
  local cmd={}
  local function out(...) cmd[#cmd+1]={...} end
  require("jieqi.scene_figure")({l=out,e=out,g=out},.50,.90,.27,20,15,16,t,pose,dir)
  return cmd
end
for _,pose in ipairs({"walk","hang","sew","serve","cane","row"}) do
  assert(not vim.deep_equal(commands(pose,.3,1),commands(pose,.75,1)),pose)
end
assert(not vim.deep_equal(commands("walk",.7,1),commands("walk",.7,-1)))

-- Track actor roots independently of rain, snow, sparks and the rest of the plate.
local trace={}
local orig=path.track
path.track=function(...)
  local x,y,h,dir,move=orig(...)
  trace[#trace+1]={x,y,h}
  return x,y,h,dir,move
end
local scenes={
  spring_festival="festival_close",qingming="festival_close",dragon_boat="festival_close",
  qixi="festival_close",mid_autumn="festival_close",double_ninth="festival_close",winter_solstice="festival_close",
  lantern_festival="lantern_street",new_year="international",valentines="international",
  labor_day="international",halloween="international",christmas="international",
}
local light=require("jieqi.landscape").light("spring","20:15")
for id,mod in pairs(scenes) do
  local s=require("jieqi."..mod)
  local view={id=id,stage="festival",near=1,day=.85}
  trace={};s.sample(view,light,0)
  local first=trace
  trace={};s.sample(view,light,2)
  assert(#first==#trace and #trace>0,id)
  local moved=false
  for i,pos in ipairs(trace) do
    local prev=first[i]
    if math.abs(pos[1]-prev[1])>.008 and math.abs(pos[2]-prev[2])>.018
      and math.abs(pos[3]-prev[3])>.009 then moved=true end
  end
  assert(moved,id.." needs at least one actor translating and changing apparent size")
end
path.track=orig
print("13 festivals: true position + perspective changes. Six articulated poses and mirrored direction passed.")
