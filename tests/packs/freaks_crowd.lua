-- Pack "freaks", all together: 15 alive for two minutes and more, the player runs and shoots. Compares the frame time with 15 normal zombies.
--   python tools/ztest.py run tests/packs/freaks_crowd.lua --mode hidden --start mission --timeout 330 --owner freaks_crowd
local NAMES = {"freaks_mower", "freaks_gnome", "freaks_grill", "freaks_couch", "freaks_baby", "freaks_paperboy", "freaks_vacuum", "freaks_mailbox"}
local M, seen, kills, bites, peak, n = nil, {}, {}, 0, 0, 0
local lua, frames, t0
local function alive() local c = 0 for _, r in ipairs(zombies.live) do if not r.dead then c = c + 1 end end return c end
local KSL, NONE = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"), {R = 0, G = 0, B = 0, A = 0}
local function around(d)                                 -- somewhere at that distance where a zombie can stand: not on a car, a roof or an invisible block
  local l, w = player():K2_GetActorLocation(), nil
  for _ = 1, 25 do
    local a, h = math.random() * 6.283, {}
    w = {X = l.X + math.cos(a) * d, Y = l.Y + math.sin(a) * d, Z = l.Z}
    if KSL:LineTraceSingleByProfile(player(), {X = w.X, Y = w.Y, Z = l.Z + 500}, {X = w.X, Y = w.Y, Z = l.Z - 300}, FName("Pawn"), false, {}, 0, h, true, NONE, NONE, 0) and math.abs(h.Location.Z - (l.Z - 60)) < 35 then return w end
  end
  return w
end
local function measure(name)
  step(function() lua, frames, t0 = 0, 0, os.clock() end) wait(10)
  step(function() local s = os.clock() - t0 note(name, {fps = frames / s, lua_ms_per_frame = lua / math.max(frames, 1) * 1000, alive = alive(), normal = #zombies.near(player():K2_GetActorLocation(), 9000) - #zombies.live, pieces = fx.count().live}) end)
end
step(function()
  local r = zc_load({"freaks"}) check(next(r.failed) == nil, "pack loads", next(r.failed) and select(2, next(r.failed))) M = r.loaded.freaks.freaks
  local real = bus.step bus.step = function(dt) local t = os.clock() real(dt) lua = (lua or 0) + os.clock() - t frames = (frames or 0) + 1 end
end)
wait_for(function() return bus.in_mission end, 8, "the mission")
local start, last, stuck = nil, nil, 0
step(function() zc_quiet(true) zc_guns(false) god(true) zombies.natural = false
  start = player():K2_GetActorLocation() start = {X = start.X, Y = start.Y, Z = start.Z}
  bus.every(2, function()                                 -- the blind runner gets stuck in house corners now and then: back to the street it goes
    local l = player():K2_GetActorLocation()
    if last and (l.X - last.X) ^ 2 + (l.Y - last.Y) ^ 2 < 90 ^ 2 then stuck = stuck + 1 player():K2_SetActorLocation(start, false, {}, true) l = start end
    last = {X = l.X, Y = l.Y}
  end)
end) wait(.6)
step(function() -- 15 of the game's own
  local g = UEHelpers.GetGameModeBase()
  for i = 1, 15 do local z = free_zombie(g[i % 3 == 0 and "FastZombies" or "BasicZombies"]) if z then z:Spawn(around(500 + 40 * i), player(), .15, 5, false) end end
  run_about(true, 9, 1)
end) wait(2) measure("15 normal zombies")
step(function() zc_quiet(true) end) wait(.6)
step(function()
  bus.on("kill", function(r, style) if not r.vanilla then kills[r.type] = (kills[r.type] or 0) + 1 end end) bus.on("bite", function() bites = bites + 1 end)
  log_id = bus.every(.25, function()
    local c = alive() peak = math.max(peak, c)
    if c < 15 then n = n % #NAMES + 1 zombies.spawn(NAMES[n], around(math.random(450, 900)), {level = 5, alone = c > 12}) end
    for _, r in ipairs(zombies.live) do local a = r.creature and r.creature.anim if a then seen[r.type .. " " .. a] = (seen[r.type .. " " .. a] or 0) + 1 end end
  end)
end)
wait(6) measure("15 freaks, no shooting")
clip("crowd", 8)
step(function() zc_guns(true) end) measure("15 freaks, shooting")
clip("crowd_shooting", 8)
for i = 1, 5 do wait(14) step(function() zc_guns(true) end) end
measure("15 freaks, at the end")
step(function()
  log_id.off() run_about(false) note("kills", kills) note("bites", bites) note("runner was stuck", stuck) note("most alive", peak) note("mowed down by mowers", M.mowed) note("money paid by vacuums", M.paid)
  local miss = {} for _, a in ipairs({"freaks_mower rev", "freaks_mower charge", "freaks_mower stall", "freaks_grill spit", "freaks_couch zap", "freaks_baby bomb", "freaks_paperboy throw", "freaks_vacuum suck", "freaks_mailbox leap", "freaks_mailbox stuck", "freaks_gnome idle", "freaks_gnome walk"}) do if not seen[a] then miss[#miss+1] = a end end
  equal(table.concat(miss, ", "), "", "every special move happened in the crowd") check(peak >= 15, "15 alive at once", peak)
  local ks = 0 for _, k in pairs(kills) do ks = ks + k end check(ks > 5, "the player kills them", ks)
  zc_quiet(true)
end)
wait(1)
step(function() equal(#zombies.live, 0, "all gone afterwards") local e = {} for k, c in pairs(bus.errors) do e[#e+1] = k .. " x" .. c end note("errors", table.concat(e, "\n")) equal(#e, 0, "no errors")
  local bad = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do local m = z.CharacterMovement if m:IsValid() and (m.MaxWalkSpeed < 50 or m.MinAnalogWalkSpeed > 0 or not m.bUseControllerDesiredRotation or z.CustomTimeDilation ~= 1 or z.AttackRange < 100) then bad = bad + 1 end end equal(bad, 0, "every pool zombie is normal again") end)
