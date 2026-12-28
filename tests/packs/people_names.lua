-- Pack "people": names stay silent in a real boss fight and come back after it; and the size of a zombie does not move where bullets hit.
--   python tools/ztest.py run tests/packs/people_names.lua --mode hidden --start mission --timeout 300
local M, bosses, g, f
local function errors() local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end return table.concat(e, "\n") end
local function near_zombies(n) local l = player():K2_GetActorLocation() for i = 1, n do local z = free_zombie(g.BasicZombies) if z then z:Spawn({X = l.X + math.cos(i * 2.4) * 330, Y = l.Y + math.sin(i * 2.4) * 330, Z = l.Z}, player(), .1, 1, false) end end end
local function up() local l = {} for a, p in pairs(M.wearers) do if not p.dead and p.z.ZombieState == 2 then l[#l+1] = p.z end end return l end
step(function() local r = zc_load({"bosses", "people"}) check(next(r.failed) == nil, "packs load", next(r.failed) and select(2, next(r.failed))) M, bosses = r.loaded.people.people, zcore.bosses M.hurry = true g = UEHelpers.GetGameModeBase() end)
wait_for(function() return bus.in_mission end, 8, "the mission")
step(function() bosses.on = false zc_quiet(true) zc_guns(false) god(true) end) wait_for(function() return M.loaded() end, 240, "loaded") wait(4.5)
local kills
local function kill_some(what)
  step(function() M.rare, M.gap, kills = 1, 0, 0 near_zombies(8) end) wait(2.6)
  for i = 1, 6 do step(function() local z = up()[1] if z then kills = kills + 1 zombies.kill(z, "normal") end end) wait(.5) end
end
local before
step(function() before = M.said end) kill_some() step(function() note("no boss: names of kills", (M.said - before) .. " of " .. kills) check(M.said > before, "names without a boss", M.said - before) end)
step(function() f = bosses.summon("bosses_pumpkin", nil, {level = 2}) check(f, "a boss comes") end) wait_for(function() return bosses.current and bosses.current.rec end, 15, "the boss") wait(4)
step(function() before = M.said end) kill_some() step(function() note("boss fight: names of kills", (M.said - before) .. " of " .. kills) check(bosses.current, "the boss is still here") check(kills > 3, "kills during the fight", kills) equal(M.said - before, 0, "silent in a boss fight")
  local b = bosses.current.rec check(not (b.creature and b.creature.people), "the boss itself is left as it is") end)
step(function() bosses.stop() end) wait(6)
step(function() before = M.said end) kill_some() step(function() check(M.said > before, "names again after the boss", M.said - before) M.rare, M.gap = 1 / 12, 8 zc_quiet(true) end) wait(1)
-- where bullets hit: the same shots past a small, a normal and a big zombie
local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
local z, res, at = nil, {}, nil
step(function() near_zombies(1) end) wait(2.6)
step(function() z = up()[1] check(z, "a target") z.CustomTimeDilation = .001 at = player():K2_GetActorLocation() z:K2_SetActorLocation({X = at.X + 400, Y = at.Y, Z = z:K2_GetActorLocation().Z}, false, {}, true)
  note("collision of body / box", z.Mesh:GetCollisionEnabled() .. " / " .. z.CapsuleComponent:GetCollisionEnabled()) z.MaxHealth = 1e6 z.ZcoreHealth = 1e6 end) wait(.4)
for _, s in ipairs({.94, 1, 1.06}) do
  step(function() z.Mesh:SetRelativeScale3D({X = s, Y = s, Z = s}) end) wait(.2)
  step(function()
    local t, q = {}, z:K2_GetActorLocation()
    for kind = 0, 5 do local n = 0 for dy = -90, 90, 5 do for dz = -100, 130, 10 do local h = {}
      if KSL:LineTraceSingle(player(), {X = q.X - 200, Y = q.Y + dy, Z = q.Z + dz}, {X = q.X + 200, Y = q.Y + dy, Z = q.Z + dz}, kind, false, {}, 0, h, true, NONE, NONE, 0) then local c = h.Component and h.Component:Get() local a = c and c:IsValid() and c:GetOwner() if a and a:IsValid() and a:GetAddress() == z:GetAddress() then n = n + 1 end end end end t[#t+1] = n end
    res[#res+1] = table.concat(t, " ")
  end)
end
step(function() note("lines that hit it (6 kinds), size .94 / 1 / 1.06", res) check(res[1] == res[2] and res[2] == res[3], "size does not change what a line hits") end)
local shots = {}
for _, s in ipairs({.94, 1.06}) do
  shots[s] = {}
  for _, y in ipairs({0, 40, 60, 75, 90, 105, 120, 140, 170}) do
    local h0
    step(function() z.Mesh:SetRelativeScale3D({X = s, Y = s, Z = s}) player():K2_SetActorLocation(at, false, {}, true) z:K2_SetActorLocation({X = at.X + 400, Y = at.Y, Z = z:K2_GetActorLocation().Z}, false, {}, true) h0 = z.ZcoreHealth
      local p, r = player(), {Pitch = 0, Yaw = math.deg(math.atan(y, 400)), Roll = 0} p.desiredFacing = r p.EquippedWeapons[1].CurrentAmmo = 50 p:SR_FireWeapon(0, r) end) wait(.45)
    step(function() shots[s][#shots[s]+1] = y .. "=" .. (z.ZcoreHealth < h0 and "hit" or "miss") end)
  end
end
step(function() local a, b = table.concat(shots[.94], " "), table.concat(shots[1.06], " ") note("real shots, small", a) note("real shots, big", b) equal(a, b, "real shots hit the same") z.CustomTimeDilation = 1 z.Mesh:SetRelativeScale3D({X = 1, Y = 1, Z = 1}) equal(errors(), "", "no errors") end)
