-- nvim --headless -u NONE -i NONE --cmd "set rtp^=." -l tests/snow.lua
local snow=require("jieqi.snow")
local motion=require("jieqi.motion")
local previous,seen={},{}
local dx,dy,n={0,0,0},{0,0,0},{0,0,0}
for step=0,600 do
  local frame={}
  snow.each(step*.1,120,function(x,y,layer,i)
    assert(x>=0 and x<1 and y>=0 and y<1)
    frame[i]={x,y}
    local old=previous[i]
    if old and y>=old[2] then
      assert(math.abs(x-old[1])<.025 and y-old[2]<.025,"jump within flight")
      dx[layer]=dx[layer]+math.abs(x-old[1])
      dy[layer]=dy[layer]+y-old[2]
      n[layer]=n[layer]+1
    elseif old then
      assert(old[2]>.97 and y<.03,"reset in midair")
    end
  end)
  assert(vim.tbl_count(frame)>55,"empty interval")
  previous=frame
end
for i=1,3 do
  assert(n[i]>0 and dx[i]>0)
  if i>1 then
    assert(dx[i]/n[i]>dx[i-1]/n[i-1],"wind lacks depth")
    assert(dy[i]/n[i]>dy[i-1]/n[i-1],"fall lacks depth")
  end
end
for _,t in ipairs({0,1,5.5,6,11,12,20,30,60,120,300,3600}) do
  local pixels=motion.frame("winter_snow",t,128,80)
  assert(next(pixels) and vim.deep_equal(pixels,motion.frame("winter_snow",t,128,80)))
  for _,other in ipairs(seen) do assert(not vim.deep_equal(pixels,other),"repeated frame") end
  seen[#seen+1]=pixels
end
local starts={}
for _=1,4 do
  local t=snow.offset()
  local frame=motion.frame("winter_snow",t,128,80)
  assert(next(frame) and vim.deep_equal(frame,motion.frame("winter_snow",t,128,80)))
  starts[vim.inspect(frame)]=true
end
assert(vim.tbl_count(starts)>1,"reused the same weather at every opening")
local light=require("jieqi.landscape").light("winter","18:00")
for _,id in ipairs({"christmas","winter_solstice"}) do
  local lib=require("jieqi."..(id=="christmas" and "international" or "festival_close"))
  local function plate(t)
    return lib.sample({id=id,near=1,day=.73,stage="festival",drop_time=1.8,snow_time=t},light,nil)
  end
  local a,b=plate(6),plate(36)
  local changed=0
  for j=0,79 do for i=0,127 do
    local x,y=i/128,j/80
    if a(x,y)~=b(x,y) then
      changed=changed+1
      if id=="winter_solstice" then
        assert(x>.40 and x<.98 and y>.04 and y<.57,"snow inside the room")
      end
    end
  end end
  assert(changed>3,id.." snow stopped")
end
print("PASS: continuous three-layer snowfall, smooth wind, distinct frames and holiday snow")
