local M={}
local sin,floor=math.sin,math.floor
-- A different starting point on an unbounded timeline for each dashboard.
-- Use the OS RNG once, without changing Lua's random state for other plugins.
function M.offset()
  local bytes = vim.uv.random(4)
  if not bytes then return (vim.uv.hrtime()%4294967296)/1024 end
  local a,b,c,d = bytes:byte(1,4)
  return (((a*256+b)*256+c)*256+d)/1024
end

local function noise(seed)
  return (sin(seed * 12.9898) * 43758.5453) % 1
end

-- Interpolate independent random targets, keeping gusts smooth across frames.
local function drift(t, salt)
  local k = floor(t)
  local f = t-k
  local a, b = noise(k+salt), noise(k+1+salt)
  return (a + (b-a)*f*f*(3-2*f))*2-1
end

M.noise,M.drift=noise,drift
return M
