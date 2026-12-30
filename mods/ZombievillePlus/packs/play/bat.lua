-- Just a bat: the night starts with a bat and nothing else, and the crates stay shut. The gun truck (shops.lua) sells the rest.
local P = ...
local zcore, G = P.zcore, P.guns
local UEHelpers = require("UEHelpers")
local bus = zcore.bus
local on = false

local function disarm(p)
  for i = 3, 1, -1 do G.set(p, i, G.EMPTY, 0, 0) end
  G.set(p, 0, G.BAT, 1, 1)
  p:SR_ReadyWeapon(0)
end
local function shut_crates()
  local g = UEHelpers.GetGameModeBase()
  g.CrateSpawningEnabled = false
  for i = 1, #g.CrateArray do                  -- a crate that is put away keeps its actor: only its box is gone
    local c = g.CrateArray[i]
    if c:IsValid() and c.WeaponCrate:IsValid() and c.WeaponCrate:IsVisible() then c:Multicast_DespawnCrate() end
  end
end

bus.on("mission", function()
  on = P.rules.start == "bat" and bus.host()
  if not on then return end
  shut_crates()
  bus.after(1, function() if on and bus.in_mission then for _, p in ipairs(G.players()) do disarm(p) end end end)
end)
bus.every(1, function() if on and bus.in_mission then shut_crates() end end).stays = true      -- in a real start a level change drops it otherwise
local function over()                          -- the game gives every gun back by itself; the crates are ours to open again
  if not on then return end
  on = false
  local g = UEHelpers.GetGameModeBase()
  if g:IsValid() and not zcore.missions.is_on("no_crates") then g.CrateSpawningEnabled = true end
end
bus.on("mission_end", over)
bus.on("stop", over)
bus.on("level", function() on = false end)
