-- Run with --mode null --start mission          (armor on, off, every character, damage, a gun with a tank, death, back to town)
-- Pictures: tests/packs/armor_show.lua
local A, save, n, z, slots
local function parts() local k = 0 for _, e in ipairs(A.live) do if e.c:IsValid() then k = k + 1 end end return k end
local function shown() local k = 0 for _, e in ipairs(A.live) do if e.c:IsValid() and e.c:IsVisible() then k = k + 1 end end return k end
local function hung(skin)                                  -- every part hangs on the right bone and is where the body is
  local m = player().CustomMesh
  for _, e in ipairs(A.live) do
    if not e.c:IsValid() or e.c.AttachParent:GetAddress() ~= m:GetAddress() then return false, "not on the body" end
    local a, b = e.c:K2_GetComponentLocation(), m:GetSocketLocation(FName("UpperChest"))
    if ((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2) ^ .5 > 60 then return false, "too far away" end
  end
  local off = A.error() if not off or off > .1 then return false, "parts are " .. tostring(off) .. " units off" end
  return true
end
local function strays()                                    -- armor parts on the player that the library has forgotten
  local known, k = {}, 0
  for _, e in ipairs(A.live) do if e.c:IsValid() then known[e.c:GetAddress()] = true end end
  for _, c in ipairs(FindAllOf("ProceduralMeshComponent") or {}) do
    if c:IsValid() and not known[c:GetAddress()] and c:GetFName():ToString():find("zcore_armor", 1, true) then local o = c:GetOwner() if o and o:IsValid() and o:GetAddress() == player():GetAddress() then k = k + 1 end end
  end
  return k
end
local function bite(d) z.CurrentTarget = player() player().CurrentHealth = player().MaxHealth local h = player().CurrentHealth z:Multicast_DamageMyTarget(d) return h - player().CurrentHealth end

step(function()
  local r = zc_load({"armor"}) equal(#r.failed, 0, "the pack loads") zc_quiet(true) god(false)
  A, save = require("zcore.armor"), require("zcore.save")
  equal(A.rank, nil, "no armor at first") equal(#A.live, 0, "nothing is worn") equal(A.soften(40), 40, "nothing is softened")
  UEHelpers.GetGameModeBase().BasicZombies.PoolArray:ForEach(function(_, e) if e:get():IsValid() then z = e:get() return true end end)
  A.wear(5, true)
end) wait(.5)
step(function() equal(strays(), 0, "put on while the mod starts: nothing is left behind") check(#A.live > 5, "and it is worn") A.wear(nil, true) end) wait(.3)
step(function() equal(strays(), 0, "nothing left after taking it off") end)
step(function() n = bite(40) check(n > 0, "a bite hurts without armor", n) end)

-- every rank: worn at once, the right number of parts, less damage each time
for r = 1, 5 do
  step(function() local t = os.clock() A.wear(r) note(A.title(r) .. ": ms to put on", math.floor((os.clock() - t) * 1000)) end) wait(.3)
  step(function()
    equal(A.rank, r, "rank") check(parts() >= 3, "parts are there", parts()) equal(shown(), parts(), "all visible") local ok, why = hung() check(ok, "rank " .. r .. " sits on the body", why)
    near(bite(40), n * (1 - A.BLOCK[r]), .6, A.title(r) .. " stops " .. A.BLOCK[r] * 100 .. "%")
  end)
end
step(function() equal(save.get("armor", {}).rank, 5, "remembered") A.wear(2, true) equal(save.get("armor", {}).rank, 5, "a try-on is not remembered") end)

step(function() local t = os.clock() for _ = 1, 200 do A.refresh() end note("ms for one look at the player (10 a second)", (os.clock() - t) / 200 * 1000) end)

-- a zombie that blows itself up next to the player
local boom, b = {}, nil
step(function() b = free_zombie(UEHelpers.GetGameModeBase().BoomerZombies) local l = player():K2_GetActorLocation() b:Spawn({X = l.X + 90, Y = l.Y, Z = l.Z + 10}, player(), 1, 1, false) end) wait(2.5)
for i, r in ipairs({0, 4}) do
  step(function() A.wear(r > 0 and r or nil, true) local p = player() p.CurrentHealth = p.MaxHealth boom[i] = p.CurrentHealth b:Multicast_SelfDestructDamage(40, p:K2_GetActorLocation()) boom[i] = boom[i] - p.CurrentHealth end) wait(.4)
end
step(function() check(boom[1] > 10, "an explosion hurts", boom[1]) near(boom[2], boom[1] * .6, .6, "and rank 4 stops 40% of it") if b.ZombieState ~= 0 then b:ReturnToPool() end end)

-- all 22 characters
step(function() slots = player().SkinEnum A.wear(3) end)
for s = 1, 22 do
  step(function() player():SetSkinEnum(s) end) wait(.3)
  step(function() equal(A.on and A.on.skin, s, "made for character " .. s) local ok, why = hung() check(ok and parts() == shown() and parts() >= 3, "character " .. s .. " wears it", why or parts()) end)
end
-- boy, girl, boy with the armor put on in the same moment: the body changes later than the number (this once left pads in the air)
for i, s in ipairs({12, 13, 17, 18, 1}) do
  step(function() player():SetSkinEnum(s) A.wear(i % 5 + 1, true) end) wait(.4)
  step(function() local ok, why = hung() check(ok, "character " .. s .. ", put on in the same moment", why) end)
end
step(function() player():SetSkinEnum(slots) A.wear(3) end) wait(.4)

-- guns with a tank on the back
step(function() A.wear(5) local p = player() for i, w in ipairs({23, 20, 32}) do p:SR_SpawnWeaponBP(w, i - 1, 1, 50, 50, 0) end end) wait(.6)
for i = 1, 3 do
  step(function() player():SR_ReadyWeapon(i - 1) end) wait(.7)
  step(function() local w = player().EquippedWeapons[i] note("tank with " .. w.DisplayName:ToString(), tostring(A.tank)) check(not A.tank or shown() < parts(), "the back pack makes room for the tank") end)
end
step(function() player():SR_SpawnWeaponBP(1, 0, 1, 50, 50, 0) player():SR_SpawnWeaponBP(1, 1, 1, 50, 50, 0) player():SR_SpawnWeaponBP(1, 2, 1, 50, 50, 0) end) wait(.4)
step(function() player():SR_ReadyWeapon(0) end) wait(.8)
step(function() equal(A.tank, false, "no tank any more") equal(shown(), parts(), "the pack is back") end)

-- a dead player in co-op walks about as a ghost, and is flesh again later
step(function() player().IsAGhost = true end) wait(.4)
step(function() equal(shown(), 0, "a ghost wears nothing") player().IsAGhost = false end) wait(.4)
step(function() equal(shown(), parts(), "back in the flesh: worn again") end)

-- off again: nothing may stay
step(function() n = {} for i, e in ipairs(A.live) do n[i] = e.c end A.wear(nil) end) wait(.4)
step(function() local left = 0 for _, c in ipairs(n) do if c:IsValid() and c:IsVisible() and c.AttachParent:IsValid() then left = left + 1 end end equal(left, 0, "taken off completely") equal(#A.live, 0, "nothing worn") equal(save.get("armor", {}).rank, 0, "also remembered") end)

-- dying, and back to town
step(function() A.wear(4) end) wait(.3)
step(function() equal(shown(), parts(), "worn before the end") zc_quiet(false) player().CurrentHealth = 0 player():SR_Die() end)
wait_for(function() return player().IsDead end, 20, "died") wait(.4)
step(function() check(shown() >= 3, "the dead body still wears it", shown()) end) wait(1.4)
step(function()                                            -- the head falls back: the big thing on the back jumps off and lands behind the body
  check(A.fall and A.fall.over, "the back piece has landed")
  local p, k = player(), 0
  for _, e in ipairs(A.live) do if e.pack and e.c:IsValid() then k = k + 1 check(not e.c.AttachParent:IsValid(), "it came off") local d = e.c:GetForwardVector() note("back piece lies", string.format("%.2f %.2f %.2f", d.X, d.Y, d.Z)) end end
  check(k > 0, "there is one", k)
end)
wait_for(function() return in_town() and not player().IsDead and UEHelpers.GetGameModeBase().CurrentGamePhase == 0 end, 90, "back in town") wait(2)
step(function() equal(A.rank, 4, "still worn in town") check(parts() >= 3 and shown() == parts(), "and it is there", parts()) local ok, why = hung() check(ok, "on the body", why) end)
step(deploy)
wait_for(mission_ready, 60, "the next mission") wait(3)
step(function() equal(strays(), 0, "nothing forgotten after all this") end)
step(function() equal(A.rank, 4, "worn in the next mission") check(parts() >= 3 and shown() == parts(), "and it is there", parts()) end)
step(function() zcore.stop() end) wait(.3)
step(function() equal(#A.live, 0, "gone when the mod stops") for k, e in pairs(zcore.bus.errors) do note("error", k .. " x" .. e) end equal(next(zcore.bus.errors), nil, "no errors") end)
