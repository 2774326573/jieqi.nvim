-- Normalized positions, drawn back to front. Sampling the same instant twice
-- (e.g. a clock refresh) does not consume randomness or advance the snow.
local M = {}
local sin, floor = math.sin, math.floor
local layers = {
  { limit=.50, flight=17, wind=.47 },
  { limit=.83, flight=10, wind=1 },
  { limit=1, flight=6, wind=1.65 },
}

function M.active(id)
  return id=="winter_snow" or id=="winter_solstice" or id=="christmas"
end

local air=require("jieqi.wind")
local noise,drift=air.noise,air.drift
M.offset=air.offset

function M.each(t, count, put, wind)
  local breeze = .073*drift(t/6.7,31) + .024*drift(t/2.9,293) + .043*drift(t/13.1,611)
  local first = 1
  for depth, layer in ipairs(layers) do
    local last = floor(count * layer.limit)
    for i=first,last do
      local flight = layer.flight * (.94 + .29*noise(i+73))
      local age = t/flight + noise(i+413)
      local generation = floor(age)
      local p = age-generation
      local seed = i*91.7 + generation*37.31
      -- Decide density at birth, never cull a visible flake mid-flight.
      local birth = t-p*flight
      if noise(seed+17) > .12+.11*drift(birth/8.3,873) then
        local origin = 1.24*noise(seed)-.12
        local phase = noise(seed+5)*6.2831853
        local sway = (.005+.012*noise(seed+9))*sin(phase+p*(8+5*noise(seed+3)))
                   + .005*sin(phase*3+p*19)
        local x = origin + layer.wind*(breeze+sway+(wind or 0)*.25*(p-.5))
        local fall = p + (noise(seed+7)-.5)*.38*p*(1-p)
        local y = 1.08*fall-.04 + .004*sin(phase+p*9)
        if x>=0 and x<1 and y>=0 and y<1 then
          put(x,y,depth,i,noise(seed+13))
        end
      end
    end
    first = last+1
  end
end

return M
