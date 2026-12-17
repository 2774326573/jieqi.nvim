-- Welcome-page only: render a two-pixel-high landscape per terminal cell.
local M = {}
local arrival=require("jieqi.arrival")

local landscape,front,motion=require("jieqi.landscape"),require("jieqi.foreground"),require("jieqi.motion")
local street=require("jieqi.lantern_street")
local close=require("jieqi.festival_close")
local spring_detail=require("jieqi.spring_detail")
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

function M.draw(dashboard, season, namespace, festival, time, light, view, sky_offset, sky, transition)
  local buf,win=dashboard.buf,dashboard.win
  local width,height=vim.api.nvim_win_get_width(win),vim.api.nvim_win_get_height(win)
  vim.api.nvim_buf_clear_namespace(buf,marks,0,-1)
  if height<12 or width<32 then return end
  light=light or landscape.light(season,"12:00")
  local pal=landscape.palette(season,light)
  local back=landscape.sample(season,light,width,height*2)
  local sky_time=time and time+(sky_offset or 0)
  local active=view and view.near>0
  local lane,offset,detail
  local fine=active and view.id=="spring_festival" and not view.international and view.near>.53
    and vim.fn.strdisplaywidth("⣿")==1
  local dots,inks
  if active then
    offset=#pal
    local renderer=view.international and international
      or (view.id=="lantern_festival" and street or close)
    vim.list_extend(pal,renderer.palette(view,light))
    -- Elapsed time drives one entrance. The per-board seed only changes the
    -- choice of destinations, stride, pauses and phase of the scenery.
    view=vim.tbl_extend("force",view,{sky=sky,snow_time=sky_time,ambient=sky_time,
      actor_time=time,actor_seed=sky_offset or 0})
    lane,view.props=renderer.sample(view,light,nil,fine)
    detail=require("jieqi.festival_pixels").frame(view,light,pal,width,height*2)
    if fine then
      dots=spring_detail.frame(view,light,sky_time,width,height,lane)
      inks=spring_detail.colors()
    end
  end
  if sky and not active then
    back=require("jieqi.sky").landscape(sky,sky_time or 0,width,height*2,pal,light,back,street.mix)
  end
  local effect=not active and time and motion.scene_effect(season,light,festival,sky)
  local moving=effect and motion.frame(effect,sky_time,width,height*2,sky) or {}
  if effect=="spring_petals" then pal[15],pal[17]="#E799AC","#FFE2E7" end
  if effect=="summer_fireflies" then pal[15],pal[17]="#B5C95F","#FAFF9C" end
  if effect=="local_rain" then pal[15],pal[17],pal[16]="#7896B0","#C2DCEC","#F5F8FE" end
  if effect=="winter_snow" or effect=="winter_solstice" then
    pal[15],pal[17],pal[16]="#94B4D1","#D1EBFF","#FFFFFF"
  end
  local foreground=not active and front.frame(festival,nil,width,height*2) or {}
  if not active and time and not festival then
    local roles={D=25,R=26,G=27,S=28,W=29,B=30}
    vim.list_extend(pal,{"#182039","#F34243","#FFC548","#FFD4A5","#FFFFFF","#4186C8"})
    arrival.mascot(time,width,height*2,function(x,y,ink)
      if x>=0 and x<width and y>=0 and y<height*2 then foreground[y*width+x]=roles[ink] or ink end
    end,sky_offset)
  end
  local function pixel(x,y)
    local at=y*width+x
    if active then
      local u,v=x/width,y/(height*2)
      -- Reveal the walkable portion and side walls first. The existing
      -- ridge is still visible in the farthest part of the approach.
      local threshold=(1-v)*.74+(1-math.abs(u-.5)*2)*.19
      local weight=view.near>=1 and 6 or math.max(0,math.min(6,math.floor(((view.near-threshold)/.21+.5)*6+.5)))
      if weight==6 then
        local role=lane(u,v)
        return detail(x,y,role) or offset+role
      end
      if weight>0 then
        local land,object=back(x,y),lane(u,v)
        local role=100+((land-1)*24+(object-1))*5+weight
        if not pal[role] then pal[role]=street.mix(pal[land],pal[offset+object],weight/6) end
        return role
      end
    end
    return foreground[at] or moving[at] or back(x,y)
  end
  local frame,fade
  if transition then
    if active and time then
      frame,fade=require("jieqi.festival_transition").begin(transition,view,width,height)
    else
      transition.frame,transition.from,transition.width=nil,nil,nil
    end
  end
  local glyph=vim.fn.strdisplaywidth("▀")==1 and "▀" or " "
  local key=table.concat(pal)..(inks and table.concat(inks) or "")
  local cache=palette_cache[namespace]
  if fade or not cache or cache.key~=key then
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
        local char=up==down and " " or glyph
        local fg,bg=pal[up],pal[down]
        local dot=dots and dots[row*width+x]
        if dot then
          char=vim.fn.nr2char(0x2800+dot.mask)
          name=name.."_dot"..dot.ink
          fg=inks[dot.ink]
          if up~=down then bg=street.mix(pal[up],pal[down],.5) end
        end
        if frame then
          local at=2*(row*width+x)
          if fade then
            name,fg,bg=fade(at,fg,bg)
            if not dot then char=fg==bg and " " or glyph end
          end
          frame[at],frame[at+1]=fg,bg
        end
        if not cache.pairs[name] then
          local spec={fg=fg,bg=bg}
          vim.api.nvim_set_hl(namespace,name,spec)
          cache.pairs[name]=spec
          cache.first=cache.first or name
        end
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
  -- Neovim occasionally rebuilds its attribute table in the middle of a
  -- large colour change. Reapply the current frame before it is displayed.
  if cache.first and not vim.api.nvim_get_hl(namespace,{name=cache.first,link=false}).fg then
    for name,spec in pairs(cache.pairs) do vim.api.nvim_set_hl(namespace,name,spec) end
  end
end
return M
