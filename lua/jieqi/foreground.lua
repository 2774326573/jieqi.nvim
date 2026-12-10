-- Small close-up sprites at the edge of the window, above the distant scene.
-- Every filled cell is a palette role, not embedded image data.
local M={}
local ink={R=8,G=9,D=19,W=20,P=21,B=10,S=17,A=15,L=13}
local sprites={
  spring_festival={
    {"..G...G..","..G...G..",".RRR.RRR.","RRPRRRPRR","RRGRRRGRR",".RRR.RRR.","..G...G..","..R...R.."},
    {"RRRR","RGRR","RRGR","RGRR","RRGR","RRRR"}},
  lantern_festival={
    {"....G....","....G....","...GGG...","..GPRPG..",".GPRRRPG.",".GPRGRPG.",".GPRRRPG.","..GPRPG..","...GGG...","....G....","...G.G..."}},
  qingming={
    {"BBBBBB....","..BBBBBB..","..L.WLBBB.","..L.LW.LBB","..W..L.L.L",".....W.W.L",".........W"}},
  dragon_boat={
    {"...LL.....","..LLD.....",".LLLDLL...","LLDDLLL...","LLLDLL....",".LDLL.....","..LL......",".BBBBBBBB.","BWWWWWWWWB","BBBBBBBBBB"}},
  qixi={
    {"..BB.......BB.","BBBWB.....BWBB","..BB.......BB.","..B.........B."},
    {".....PP...","....P..P..","...P....P.","..P.....P.","...P...P..","....P.P...","....GW....","...GGW...."}},
  mid_autumn={
    {"..GGGG..",".GAAAAG.","GAAPPAAG","GAPGGPAG","GAAPPAAG",".GAAAAG.","..GGGG..","WWWWWWWW"}},
  double_ninth={
    {"...GG.....","..GGGG.GG.","...GG.GGGG","....L..GG.","...LL.L...","...LLLL...","..AAAAA...","..ARRRA...","...AAA...."}},
  winter_solstice={
    {"....W.......","...W..W.....","....W.W.....","......W.....","WWWWWWWWWWWW","BPPGPPPGPPWB",".BWWWWWWWWB.","..BBBBBBBB.."}},
}
local anchors={
  spring_festival={{.09,.06},{.92,.56}},lantern_festival={{.91,.075}},qingming={{.085,.07}},
  dragon_boat={{.12,.74}},qixi={{.91,.11},{.11,.76}},mid_autumn={{.84,.76}},
  double_ninth={{.12,.71}},winter_solstice={{.85,.71}},
}
function M.frame(id,t,w,h)
  local out={}
  local shapes=sprites[id]
  if not shapes then return out end
  local scale=w>=110 and 2 or 1
  for k,shape in ipairs(shapes) do
    local a=anchors[id][k]
    local sway=t and (id=="lantern_festival" or id=="spring_festival" or id=="qingming")
      and math.floor(math.sin(t*1.4+k)*1.8) or 0
    local ox=math.floor(a[1]*w-#shape[1]*scale/2)+sway
    local oy=math.floor(a[2]*h)
    for y,text in ipairs(shape) do
      for x=1,#text do
        local c=ink[text:sub(x,x)]
        if c then
          for dx=0,scale-1 do
            for dy=0,scale-1 do
              local px,py=ox+(x-1)*scale+dx,oy+(y-1)*scale+dy
              if px>=0 and px<w and py>=0 and py<h then out[py*w+px]=c end
            end
          end
        end
      end
    end
  end
  return out
end
return M
