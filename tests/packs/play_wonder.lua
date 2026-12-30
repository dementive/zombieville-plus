-- Pack play, wonder guns: the golden crate, each of the three guns doing its thing, your own gun back afterwards, and the drop from
-- a kill.
--   python tools/ztest.py run tests/packs/play_wonder.lua --mode null --start mission --timeout 300
local UEHelpers = require("UEHelpers")
local P, W, G
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function clear_all() for _, z in ipairs(alive()) do zombies.kill(z, "normal") end end
local had
local function slot_of(id) for i = 0, 3 do if W.holding(player(), i) == id then return i end end end
local z1
local function ahead(d, side) z1 = zombies.spawn("w6", zc_ahead(d, side or 0), {level = 3}) return z1 end
local function yaw()                            -- towards the zombie in question (in play the shot brings its own aim)
  local q, l = z1.z:K2_GetActorLocation(), player():K2_GetActorLocation()
  return math.deg(math.atan(q.Y - l.Y, q.X - l.X))
end

step(function()
  zc_load({"play"}) P = zcore.packs.loaded.play.api W, G = P.wonder, P.guns
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  W.chance = 0
  zombies.define("w6", {base = "Basic", chance = 0, health = 1})
end)
wait_for(function() return bus.in_mission end, 10, "mission")        -- before quieting: the mod knows a mission by its spawning
step(function() zombies.natural = false zc_quiet(true) zc_guns(false) god(true) end)
wait(5)
step(function() had = G.enum(player(), 1) note("slot 2 before", tostring(had)) end)

---------------------------------------------------------------- the crate
step(function() check(W.drop(zc_ahead(400, 0)), "a golden crate lands") check(W.lying() ~= nil, "it is lying there") end)
wait(.5)
step(function() local c = W.lying().at player():K2_SetActorLocation({X = c.X, Y = c.Y, Z = c.Z + 90}, false, {}, true) end)
wait(.6)
step(function()
  check(W.lying() and W.lying().open, "walking into it opens it")
  local n = 0 for i = 0, 3 do if W.holding(player(), i) then n = n + 1 end end
  equal(n, 1, "with one wonder gun inside")
end)
wait(3.5)
step(function() check(W.lying() == nil, "and then it is gone") end)

---------------------------------------------------------------- the three guns
step(function() for i = 0, 3 do if W.holding(player(), i) then had = had end end W.give(player(), "ray") end)
wait(1)
step(function() local s = slot_of("ray") check(s ~= nil, "the ray gun is in a slot", s) equal(G.at(player(), s).Damage, 0, "its own bullets do nothing") ahead(600) end)
wait(3.5)
step(function() check(#alive() == 1, "a zombie stands ahead", #alive()) check(W.fire(player(), slot_of("ray"), yaw()), "the ray gun fires") end)
wait(1.5)
step(function() check(z1.z.ZombieState ~= 2, "the splash takes it") clear_all() W.give(player(), "bubble") end)
wait(1.5)
step(function() ahead(500) end)
wait(3.5)
step(function() check(slot_of("bubble") ~= nil, "the bubble blaster is in a slot") W.fire(player(), slot_of("bubble"), yaw()) end)
wait(1.6)
step(function()                                  -- only what you see goes up; where it is for the game stays on the ground
  local up = z1.z.Mesh:K2_GetComponentLocation().Z - z1.z:K2_GetActorLocation().Z
  check(z1.z.ZombieState == 2 and up > 40, "the zombie floats", math.floor(up))
end)
wait(2)
step(function() check(z1.z.ZombieState ~= 2, "and pops") clear_all() W.give(player(), "fish") end)
wait(1.5)
step(function() ahead(180) end)
wait(3.5)
step(function()
  local s = slot_of("fish")
  check(s ~= nil, "the fish is in a slot", s)
  note("zombie", string.format("state %d, %.0f away", z1.z.ZombieState, zcore.missions.dist(z1.z:K2_GetActorLocation(), player():K2_GetActorLocation())))
  player():SR_ReadyWeapon(s)
end)
wait(1)
step(function() player():SR_BeginMelee(slot_of("fish")) end)
wait(1.5)
step(function() check(z1.z.ZombieState ~= 2, "one slap and it is down") clear_all() end)

---------------------------------------------------------------- running dry
step(function() local s = slot_of("ray") if not s then W.give(player(), "ray") end end)
wait(1)
step(function() local s = slot_of("ray") had = s G.at(player(), s).CurrentAmmo = 0 end)
wait(2)
step(function() check(slot_of("ray") == nil, "an empty wonder gun goes back") check(G.enum(player(), had) ~= 29, "and your own is there", G.enum(player(), had)) end)

---------------------------------------------------------------- the drop from a kill, once a night
step(function() W.chance = 1 ahead(600) end)
wait(3.5)
step(function() zombies.kill(z1.z, "normal") end)
wait(.5)
step(function() check(W.lying() ~= nil, "a kill can leave a golden crate") end)
wait(.2)
step(function()
  W.chance = 0
  check(#zcore.bus.errors == 0, "no errors", zcore.bus.errors[1])
end)
