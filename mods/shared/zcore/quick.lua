-- zcore.quick: makes the everyday look-ups cheap. Nothing to call: it starts itself (zcore.fx loads it).
-- UEHelpers.GetPlayer / GetPlayerController / GetWorld / GetGameModeBase search through every object of the game, about 75
-- millionths of a second EACH TIME, and all packs together ask dozens of times per frame. Here the controller is remembered
-- and looked up again twice a second, when it is gone, and when a level loads. The answers are the same as before.
--   quick.camera()   the camera manager, remembered in the same way
local Q = {looked = 0}
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
local slow = UEHelpers.zcore_slow or UEHelpers.GetPlayerController -- the original, also after a reload
UEHelpers.zcore_slow = slow
local pc, cam
local function fast()
  if pc and pc:IsValid() then return pc end
  Q.looked = Q.looked + 1
  pc, cam = slow(), nil
  return pc
end
function Q.camera()
  if cam and cam:IsValid() then return cam end
  local c = fast()
  cam = c:IsValid() and c.PlayerCameraManager or nil
  return cam and cam:IsValid() and cam or nil
end
local function forget() pc, cam = nil, nil end
UEHelpers.GetPlayerController = fast
B.on("level", forget, "quick")
B.on("stop", function() UEHelpers.GetPlayerController = slow end, "quick")
local t = 0
B.on("frame", function(dt) t = t + dt if t > .5 then t = 0 forget() end end, "quick")
return Q
