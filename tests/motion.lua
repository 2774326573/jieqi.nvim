local motion=require("jieqi.motion")
local ids={"spring_festival","lantern_festival","qingming","dragon_boat",
  "qixi","mid_autumn","double_ninth","winter_solstice"}
for _,id in ipairs(ids) do
  assert(motion.supports(id))
  local a=motion.frame(id,.25,110,76)
  local b=motion.frame(id,1.3,110,76)
  assert(next(a) and next(b) and not vim.deep_equal(a,b),id)
  local lo,hi=1,9
  if id=="winter_solstice" then lo,hi=15,17 end
  for _,frame in ipairs({a,b}) do
    for pos,color in pairs(frame) do
      assert(pos>=0 and pos<110*76 and color>=lo and color<=hi,id)
    end
  end
end
assert(not motion.supports(nil) and vim.tbl_isempty(motion.frame(nil,0,110,76)))
print("All eight festival animations change over time")
