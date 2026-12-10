local sections=require("jieqi.welcome").sections()
local run=function() end
local preset={
  {key="f",desc="查找文件",action=run,enabled=true},
  {key="R",desc={{"最近",hl="desc"},{"文件",hl="title"}},action=":oldfiles"},
  {key="?",desc="自定义",text={{"custom"}},action=":help"},
  {section="recent_files"},
}
local items=sections[2][1]({opts={preset={keys=preset}}})
assert(items[1].text[1][1]=="f" and items[1].text[1].hl=="key")
assert(items[1].text[2][1]=="   " and items[1].text[3][1]=="查找文件")
assert(items[1].key=="f" and items[1].action==run and items[1].enabled)
assert(preset[1].text==nil)
assert(items[2].text[1][1]=="R" and items[2].text[4][1]=="文件")
assert(items[3].text[1][1]=="custom" and items[4].text==nil)
for i,key in ipairs({"t","C","w","i"}) do
  local item=sections[i+2]
  assert(item.text[1][1]==key and item.key==key and item.action)
end
print("Welcome renders shortcuts on the left while preserving actual mappings")
