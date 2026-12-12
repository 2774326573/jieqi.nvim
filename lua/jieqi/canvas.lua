-- Welcome-page only: render a two-pixel-high landscape per terminal cell.
local M = {}

local landscape,front,motion=require("jieqi.landscape"),require("jieqi.foreground"),require("jieqi.motion")
local street=require("jieqi.lantern_street")
local close=require("jieqi.festival_close")
local international=require("jieqi.international")
local marks = vim.api.nvim_create_namespace("jieqi-canvas")
local palette_cache={}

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

function M.draw(dashboard, season, namespace, festival, time, light, view, intl_id)
  local buf,win=dashboard.buf,dashboard.win
  local width,height=vim.api.nvim_win_get_width(win),vim.api.nvim_win_get_height(win)
  vim.api.nvim_buf_clear_namespace(buf,marks,0,-1)
  if height<12 or width<32 then return end
  light=light or landscape.light(season,"12:00")
  local pal=landscape.palette(season,light)
  local back=landscape.sample(season,light,width,height*2)
  local active=view and view.near>0
  local lane,offset
  if active then
    offset=#pal
    local renderer=view.id=="lantern_festival" and street or close
    vim.list_extend(pal,renderer.palette(view,light))
    lane=renderer.sample(view,light,time)
  end
  local moving=not active and time and motion.frame(motion.scene_effect(season,light,festival),time,width,height*2) or {}
  local foreground={}
  if not active then
    if festival then
      foreground=front.frame(festival,time,width,height*2) or {}
    elseif intl_id then
      local intl_pal=international.palette(intl_id)
      if #intl_pal>0 then
        local intl_offset=#pal
        vim.list_extend(pal,intl_pal)
        foreground=international.frame(intl_id,time,width,height*2,intl_offset) or {}
      end
    end
  end
  local function pixel(x,y)
    local at=y*width+x
    if active then
      local u,v=x/width,y/(height*2)
      -- Reveal the walkable portion and side walls first. The existing
      -- ridge is still visible in the farthest part of the approach.
      local threshold=(1-v)*.74+(1-math.abs(u-.5)*2)*.19
      local weight=view.near>=1 and 6 or math.max(0,math.min(6,math.floor(((view.near-threshold)/.21+.5)*6+.5)))
      if weight==6 then return offset+lane(u,v) end
      if weight>0 then
        local land,object=back(x,y),lane(u,v)
        local role=100+((land-1)*24+(object-1))*5+weight
        if not pal[role] then pal[role]=street.mix(pal[land],pal[offset+object],weight/6) end
        return role
      end
    end
    return foreground[at] or moving[at] or back(x,y)
  end
  local glyph=vim.fn.strdisplaywidth("▀")==1 and "▀" or " "
  local key=table.concat(pal)
  local cache=palette_cache[namespace]
  if not cache or cache.key~=key then
    cache={key=key,pairs={}}
    palette_cache[namespace]=cache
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
        local down,up=pixel(x,2*row+1),pixel(x,2*row)
        local name="JieqiCanvas"..up.."_"..down
        if not cache.pairs[name] then
          vim.api.nvim_set_hl(namespace,name,{fg=pal[up],bg=pal[down]})
          cache.pairs[name]=true
        end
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

