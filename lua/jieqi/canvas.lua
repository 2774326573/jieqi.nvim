-- Welcome-page only: render a two-pixel-high landscape per terminal cell.
local M = {}

local scenes = {
  spring = {"#142520","#1D382D","#2A4D3B","#355E47","#638573","#DA9EAD","#E7D5A4"},
  summer = {"#10262D","#14343C","#1D4750","#265962","#428479","#F0ACB7","#E6D796"},
  autumn = {"#2B211B","#382A21","#50392A","#604435","#9F6941","#E9A65E","#EEC788"},
  winter = {"#19232E","#222F3D","#2D4052","#394F61","#668398","#BA6975","#D7EAEE"},
}

-- A fixed, deterministic scene. No text-width-dependent position assumptions
-- enter the mountain or tree geometry.
local function hash(x, y)
  return (x * 137 + y * 199 + x * y * 17 + x*x*13 + y*y*7) % 257
end

local function ellipse(x,y,cx,cy,rx,ry)
  return ((x-cx)/rx)^2+((y-cy)/ry)^2 <= 1
end

local function paint(season, gx, gy, width, pixels, no_moon, phase, progress)
  local x,y=gx/width,gy/pixels
  local ridge = .49 + .075*math.sin(10*x+1) + .045*math.sin(21*x) + .022*math.cos(37*x)
  local near = .64 + .09*math.sin(10*x-1) + .035*math.cos(24*x+.3)
  local h=hash(gx,gy)
  local col=y>.23 and 2 or 1
  if y>ridge then col=3 end
  if y>near then col=4 end
  if y>.82+.025*math.sin(20*x) then col=2 end
  if y>.84 and h%29==0 then col=5 end
  if phase=="day" and ellipse(x,y,.69,.14,.033,.073) then
    col=9
  elseif phase=="dawn" or phase=="dusk" then
    local a=progress or .5
    local cx=phase=="dawn" and .72 or .84
    local cy=phase=="dawn" and (.53-.27*a) or (.26+.27*a)
    if y<=ridge and ellipse(x,y,cx,cy,.045,.105) then col=9 end
  elseif not no_moon and ellipse(x,y,.83,.19,.045,.105) then
    col=7
  end

  if season=="summer" then
    if ellipse(x,y,.12,.91,.09,.045) or ellipse(x,y,.88,.93,.09,.037) then col=5 end
    if math.abs(x-.15)<.006 and y>.76 and y<.91 then col=5 end
    if ellipse(x,y,.15,.76,.026,.036) or ellipse(x,y,.13,.77,.02,.024) then col=6 end
    if ellipse(x,y,.88,.86,.015,.025) then col=6 end
  else
    local branch=.045+.57*x + .025*math.sin(14*x)
    if x<.32 and (math.abs(y-branch)<.018 or (x>.13 and y>.09 and math.abs(y-(.23-.58*x))<.013)) then col=5 end
    if x<.32 and math.abs(y-branch)<(season=="winter" and .054 or .13) and h%5==0 then col=6 end
    if season=="winter" and h==3 then col=7 end
    if season=="autumn" and x>.7 and y>.3 and y<.8 and h%47==0 then col=6 end
  end

  return col
end

local marks = vim.api.nvim_create_namespace("jieqi-canvas")

-- Draw scenery through whitespace in both panes. Keep each visible glyph
-- (including its extra cell for wide characters) unobstructed.
function M.ranges(width, line)
  local ranges,col={},0
  for start,stop in line:gmatch("()%S+()") do
    local first=math.min(width,vim.fn.strdisplaywidth(line:sub(1,start-1)))
    local last=math.min(width,vim.fn.strdisplaywidth(line:sub(1,stop-1)))
    if first>col then ranges[#ranges+1]={col,first} end
    col=last
    if col>=width then break end
  end
  if col<width then ranges[#ranges+1]={col,width} end
  return ranges
end

local function blend(rgb, target, amount)
  local a,b=tonumber(rgb:sub(2),16),tonumber(target:sub(2),16)
  local function component(shift)
    local x,y=math.floor(a/shift)%256,math.floor(b/shift)%256
    return math.floor(x+(y-x)*amount+.5)
  end
  return ("#%02X%02X%02X"):format(component(65536),component(256),component(1))
end

function M.draw(dashboard, season, namespace, festival, time, phase, progress)
  local buf,win=dashboard.buf,dashboard.win
  local width,height=vim.api.nvim_win_get_width(win),vim.api.nvim_win_get_height(win)
  vim.api.nvim_buf_clear_namespace(buf,marks,0,-1)
  if height<12 or width<32 then return end
  local moving = time and require("jieqi.motion").frame(festival,time,width,2*height) or {}
  local pal=vim.list_extend(vim.deepcopy(assert(scenes[season])),{"#B34A4D","#F6CC8C"})
  local no_moon=time~=nil and festival=="mid_autumn"
  if phase=="dawn" or phase=="dusk" then
    pal[1],pal[2]=blend(pal[1],"#804C62",.54),blend(pal[2],"#C17C62",.60)
  elseif phase=="day" then
    pal[1],pal[2]=blend(pal[1],"#709FB3",.64),blend(pal[2],"#A3B8AC",.56)
  end
  local glyph=vim.fn.strdisplaywidth("▀")==1 and "▀" or " "
  if not time then
    for up,u in ipairs(pal) do
      for down,d in ipairs(pal) do
        vim.api.nvim_set_hl(namespace,"JieqiCanvas"..up..down,{fg=u,bg=d})
      end
    end
  end

  if vim.api.nvim_buf_line_count(buf)<height then
    local pad={}
    for row=vim.api.nvim_buf_line_count(buf)+1,height do
      dashboard.lines[row]=""
      pad[#pad+1]=""
    end
    vim.bo[buf].modifiable=true
    vim.api.nvim_buf_set_lines(buf,-1,-1,false,pad)
    vim.bo[buf].modifiable=false
  end
  for row=0,height-1 do
    local ranges=M.ranges(width,dashboard.lines[row+1] or "")
    for _,span in ipairs(ranges) do
      local chunks={}
      for x=span[1],span[2]-1 do
        local down=moving[(2*row+1)*width+x] or paint(season,x,2*row+1,width,2*height,no_moon,phase,progress)
        local up=moving[2*row*width+x] or paint(season,x,2*row,width,2*height,no_moon,phase,progress)
        local name="JieqiCanvas"..up..down
        local char=up==down and " " or glyph
        local prev=chunks[#chunks]
        if prev and prev[2]==name then prev[1]=prev[1]..char
        else chunks[#chunks+1]={char,name} end
      end
      if #chunks>0 then
        vim.api.nvim_buf_set_extmark(buf,marks,row,0,{
          virt_text=chunks,virt_text_win_col=span[1],virt_text_pos="overlay",priority=90,
        })
      end
    end
  end
end
return M
