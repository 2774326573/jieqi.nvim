local sections=require("jieqi.welcome").sections()
assert(not package.loaded["jieqi.festival_cycle"], "creating sections loaded festival scenes")
assert(not package.loaded["jieqi.international"], "creating sections loaded international scenes")
local run=function() end
local preset={
  {key="f",desc="查找文件",action=run,enabled=true},
  {key="R",desc={{"最近",hl="desc"},{"文件",hl="title"}},action=":oldfiles"},
  {key="?",desc="自定义",text={{"custom"}},action=":help"},
  {section="recent_files"},
}
local groups=sections[2]({opts={preset={keys=preset}}})
local items,tools=groups[1],groups[2]
assert(items[1].text[1][1]=="f" and items[1].text[1].hl=="key")
assert(items[1].text[2][1]=="   " and items[1].text[3][1]=="查找文件")
assert(items[1].key=="f" and items[1].action==run and items[1].enabled)
assert(preset[1].text==nil)
assert(items[2].text[1][1]=="R" and items[2].text[4][1]=="文件")
assert(items[3].text[1][1]=="custom" and items[4].text==nil)
for i,key in ipairs({"t","C","w","i"}) do
  local item=tools[i]
  assert(item.text[1][1]==key and item.key==key and item.action)
end
local width
for _,item in ipairs({items[1],items[2],tools[1],tools[2],tools[3],tools[4]}) do
  local cells=0
  for _,chunk in ipairs(item.text) do cells=cells+vim.api.nvim_strwidth(chunk[1]) end
  width=width or cells
  assert(item.align=="center" and cells==width)
end
print("Welcome centers one aligned key-and-description block without changing mappings")
