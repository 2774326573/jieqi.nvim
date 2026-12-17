-- Keep one frame of resolved colours per visible festival canvas. A change of
-- stage or scene starts from what is on screen, including an interrupted fade.
local mix=require("jieqi.lantern_street").mix
local M={}
function M.ease(x)
  x=math.max(0,math.min(1,x))
  return x*x*(3-2*x)
end

function M.begin(state,view,w,h)
  local key=table.concat({view.id,view.stage or "",view.cue or ""},"/")
  local now=state.clock and state.clock() or vim.uv.hrtime()/1e9
  if state.width~=w or state.height~=h then
    state.from,state.frame=nil,{}
    state.width,state.height=w,h
  elseif state.key~=key then
    state.from,state.frame,state.start=state.frame,{},now
  end
  state.key=key
  if not state.from then return state.frame end
  local p=M.ease((now-state.start)/(state.duration or .60))
  if p>=1 then state.from=nil;return state.frame end
  local colors,pairs,next_id={},{},0
  local function tint(a,b)
    if not a or a==b then return b end
    local row=colors[a]
    if not row then row={};colors[a]=row end
    if not row[b] then row[b]=mix(a,b,p) end
    return row[b]
  end
  return state.frame,function(at,fg,bg)
    fg=tint(state.from[at],fg)
    bg=tint(state.from[at+1],bg)
    -- Reuse a bounded set of highlight names instead of inventing a new
    -- highlight for every intermediate RGB value on every transition.
    local key=fg..bg
    local name=pairs[key]
    if not name then
      next_id=next_id+1
      name="JieqiFade"..next_id
      pairs[key]=name
    end
    return name,fg,bg
  end
end
return M
