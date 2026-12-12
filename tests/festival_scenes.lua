local cycle=require("jieqi.festival_cycle")
local seasons=require("jieqi.landscape")
local close=require("jieqi.festival_close")
local lantern=require("jieqi.lantern_street")
local panel=require("jieqi.canvas")
local dt={
  {"spring_festival","2027-02-06","2027-02-04","2027-02-05","2027-02-07"},
  {"lantern_festival","2027-02-20","2027-02-18","2027-02-19","2027-02-21"},
  {"qingming","2027-04-05","2027-04-03","2027-04-04","2027-04-06"},
  {"dragon_boat","2027-06-09","2027-06-07","2027-06-08","2027-06-10"},
  {"qixi","2027-08-08","2027-08-06","2027-08-07","2027-08-09"},
  {"mid_autumn","2027-09-15","2027-09-13","2027-09-14","2027-09-16"},
  {"double_ninth","2027-10-08","2027-10-06","2027-10-07","2027-10-09"},
  {"winter_solstice","2027-12-22","2027-12-20","2027-12-21","2027-12-23"},
}
local shades={}
local function hash(lib,view,light,t)
  local get=lib.sample(view,light,t)
  local acc,pal={},lib.palette(view,light)
  assert(#pal==24)
  for j=0,59 do for i=0,119 do
    local c=get(i/120,j/60)
    assert(type(pal[c])=="string" and pal[c]:match("^#%x%x%x%x%x%x$"))
    acc[#acc+1]=string.char(c+64)
  end end
  return table.concat(acc),table.concat(pal)
end
for _,c in ipairs(dt) do
  local id,iso,d2,d1,dn=unpack(c)
  assert(require("jieqi.dates").festival(iso)==id)
  local a,b,v,e=assert(cycle.view(d2,"19:40")),assert(cycle.view(d1,"19:40")),assert(cycle.view(iso,"12:15",id)),assert(cycle.view(dn,"08:10"))
  assert(a.id==id and b.id==id and e.id==id and v.near==1 and a.near<b.near and b.near<v.near and e.near<1)
  assert(cycle.title(a) and cycle.title(b) and cycle.title(e) and not cycle.title(v))
  assert(1-cycle.view(d1,"23:59").near<.001 and cycle.view(dn,"00:00").near==1)
  local lib=id=="lantern_festival" and lantern or close
  local day=seasons.light("spring","12:00","06:10","18:20")
  local dusk=seasons.light("spring","18:35","06:10","18:20")
  local night=seasons.light("spring","21:05","06:10","18:20")
  local sample,dp=hash(lib,v,day,nil)
  assert(not shades[sample]);shades[sample]=id
  local _,np=hash(lib,v,night,nil)
  local _,sp=hash(lib,v,dusk,nil)
  assert(dp~=np and dp~=sp and sp~=np)
  assert(hash(lib,v,night,.4)~=hash(lib,v,night,1.6),id.." should animate")
  assert(hash(lib,b,day,nil)~=hash(lib,e,day,nil),id.." setup and aftermath")
  assert(hash(lib,a,day,nil)~=sample)
end
assert(not cycle.view("2027-06-01","23:59"))
assert(not cycle.view("2037-12-22","12:00"))
local regions=panel.ranges(18,"  端午  r 搜索")
assert(regions[1][2]==2 and regions[2][1]==6 and regions[#regions][2]==18)
print("Eight unique full-screen scenes, calendar and phase boundaries, day/dusk/night, animation and text clearance passed")

local spring_eve=assert(cycle.view("2027-02-05","23:59"))
local spring_zero=assert(cycle.view("2027-02-06","00:00"))
assert(spring_eve.cue=="vigil" and spring_zero.cue=="midnight")
assert(cycle.view("2027-02-06","00:19").cue=="midnight")
assert(not cycle.view("2027-02-06","00:20").cue)
assert(not cycle.view("2027-02-05","23:44").cue)
assert(not cycle.view("2027-02-20","00:04").cue)
local midnight=seasons.light("winter","00:00","07:08","18:03")
local no_cue=vim.tbl_extend("force",{},spring_zero)
no_cue.cue=nil
assert(hash(close,spring_zero,midnight,.5)~=hash(close,no_cue,midnight,.5))
print("Spring Festival: vigil, midnight fireworks, and end-of-cue boundaries passed")

local detail=require("jieqi.spring_detail")
local normal=assert(cycle.view("2027-02-06","00:20","spring_festival"))
for _,size in ipairs({{48,18},{80,24},{144,37}}) do
  local w,h=unpack(size)
  local function frame(view,t)
    return detail.frame(view,midnight,t,w,h,close.sample(view,midnight,t,true))
  end
  local lanterns=frame(normal,.5)
  local fireworks=frame(spring_zero,.5)
  assert(next(lanterns) and vim.tbl_count(fireworks)>vim.tbl_count(lanterns))
  assert(not vim.deep_equal(fireworks,frame(spring_zero,1.3)))
  for at,dot in pairs(fireworks) do
    assert(at>=0 and at<w*h and dot.mask>0 and dot.mask<=255)
    assert(vim.fn.strdisplaywidth(vim.fn.nr2char(0x2800+dot.mask))==1)
  end
  for at,dot in pairs(lanterns) do
    assert(at>=0 and at<w*h and dot.ink>=4)
  end
end
print("Spring details: 2x4 masks, three terminal sizes, animation and midnight-only sky sparks passed")
