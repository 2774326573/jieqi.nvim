local l,m,f=require("jieqi.landscape"),require("jieqi.motion"),require("jieqi.foreground")
local hashes={}
for h=0,23 do
  local light=l.light("winter",("%02d:00"):format(h),"07:00","17:00")
  local pal=l.palette("winter",light)
  local sample=l.sample("winter",light,112,68)
  assert(#pal==24)
  for y=0,67 do for x=0,111 do assert(pal[sample(x,y)]) end end
  hashes[table.concat(pal)]=true
end
assert(vim.tbl_count(hashes)>=19)
assert(l.shichen("23:00")=="子时" and l.shichen("00:59")=="子时")
assert(l.shichen("01:00")=="丑时" and l.shichen("22:59")=="亥时")
local noon=l.light("winter","12:00","07:00","17:00")
local morning=l.light("winter","07:00","07:00","17:00")
assert(noon.daylight>morning.daylight and morning.glow>noon.glow)
assert(l.light("winter","06:59","07:00","17:00").daylight<.33)
assert(m.scene_effect("spring",noon)=="spring_petals")
assert(m.scene_effect("summer",noon)=="birds")
assert(m.scene_effect("summer",l.light("summer","21:00"))=="summer_fireflies")
for _,id in ipairs({"spring_petals","birds","summer_fireflies","autumn_leaves","winter_snow"}) do
  local a,b=m.frame(id,.2,112,74),m.frame(id,1.4,112,74)
  assert(next(a) and next(b) and not vim.deep_equal(a,b),id)
end
local signs={}
for _,id in ipairs({"spring_festival","lantern_festival","qingming","dragon_boat","qixi","mid_autumn","double_ninth","winter_solstice"}) do
  local pixels=f.frame(id,nil,112,74)
  assert(vim.tbl_count(pixels)>35,id)
  local sig={}
  for pos,col in pairs(pixels) do
    assert(pos>=0 and pos<112*74 and col>=8 and col<=21)
    local x=pos%112
    assert(x<35 or x>75,id.." intrudes into screen center")
    sig[#sig+1]=pos..":"..col
  end
  table.sort(sig)
  sig=table.concat(sig,",")
  assert(not signs[sig],id)
  signs[sig]=true
  assert(m.scene_effect("spring",noon,id)==id)
end
print("24-hour palette, shichen boundaries, seasonal particles and eight distinct foregrounds passed")

