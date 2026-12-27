-- Run the shared library and packs inside a test game, straight from the workspace (no restart after changes).
--   zc_load({"example"})   (re)load zcore and these packs from mods/ZombievillePlus/packs. Also sets the globals
--                          zcore, zombies, fx, bus. Call it again after changing any file.
--   zc_quiet(true)         stop natural spawning and send every zombie home, for a clean test
--   zc_ahead(dist, side)   a point in front of the player
--   zc_guns(false)         empty the player's guns so nothing shoots by itself (the Smart Gun does)
--   zc_shoot(slot, z)      fire one shot of a gun slot (0-3) at a zombie
function zc_load(packs)
  if zcore then zcore.stop() end
  for k in pairs(package.loaded) do if k == "zcore" or k:find("^zcore%.") then package.loaded[k] = nil end end
  local shared = ZMOD .. "/mods/shared/?.lua;"
  if package.path:sub(1, #shared) ~= shared then package.path = shared .. package.path end
  zcore = require("zcore")
  zcore.root = ZMOD .. "/mods/ZombievillePlus"
  zcore.fx.art = ZMOD .. "/art/fx"
  zcore.save.open(ZMOD .. "/reports/save_" .. tostring(math.random(1, 1e9)) .. ".lua")
  zcore.start()
  zombies, fx, bus = zcore.zombies, zcore.fx, zcore.bus
  zcore.maps.no_flight = true                              -- the opening camera flight locks the controls for 4 seconds: tests that want it set this to false
  for _, p in ipairs(packs or {}) do zcore.packs.load(zcore.root .. "/packs", p) end
  return {loaded = zcore.packs.loaded, failed = zcore.packs.failed}
end
function zc_quiet(on)
  UEHelpers.GetGameModeBase().SpawningEnabled = not on
  if on then for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then z:ReturnToPool() end end end
end
function zc_ahead(d, s) local l = player():K2_GetActorLocation() return {X = l.X + (d or 500), Y = l.Y + (s or 0), Z = l.Z} end
function zc_guns(on)
  player().EquippedWeapons:ForEach(function(_, w) w = w:get() if w:IsValid() then w.CurrentAmmo = on and w.MaxAmmo or 0 end end)
end
function zc_shoot(slot, z)
  local p = player()
  local a, b = p:K2_GetActorLocation(), z:K2_GetActorLocation()
  local r = {Pitch = 0, Yaw = math.deg(math.atan(b.Y - a.Y, b.X - a.X)), Roll = 0}
  p.desiredFacing = r
  p.EquippedWeapons[slot + 1].CurrentAmmo = 50
  p:SR_FireWeapon(slot, r)
end
return "zc loaded"
