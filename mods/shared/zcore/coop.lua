-- zcore.coop: playing with friends. One small number that the host shows to every guest who also has the mod.
--   coop.tell(1234)      host: guests can read this number from now on (0 .. 999999)
--   coop.heard()         guest: the host's number, or nil when the host does not have the mod
--   coop.code("carnevil")    a name turned into such a number; the same on every computer
-- How: the engine gives every player a "Score" that travels from the host to everybody by itself, and the game never uses it.
-- zcore.maps uses it so that guests build the same map as the host. There is no way back from a guest to the host.
local C = {}
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
local BASE = 4000000 -- far away from any real score
local said
function C.code(name) local n = 7 for i = 1, #name do n = (n * 31 + name:byte(i)) % 999983 end return n end
local function put()
  local p = UEHelpers.GetPlayerController()
  local s = p:IsValid() and p.PlayerState
  if s and s:IsValid() and s.Score ~= BASE + said then s.Score = BASE + said end
end
function C.tell(n) said = math.floor(n) % 1000000 if B.host() then put() end end
function C.heard()
  local s = UEHelpers.GetGameStateBase()
  if not (s and s:IsValid()) then return nil end
  local found
  s.PlayerArray:ForEach(function(_, p) p = p:get() if p:IsValid() and p.Score >= BASE and p.Score < BASE + 1000000 then found = math.floor(p.Score - BASE + .5) return true end end)
  return found
end
B.every(1, function() if said and B.host() then put() end end)
B.on("level", function() B.every(1, function() if said and B.host() then put() end end) end, "coop") -- timers end with the level
return C
