-- Run with --mode hidden --start town
-- The whole life of Rest In Pieces: build, land, run about for 60 s, zombies, every native, every feature, crates, die, go home, nothing left behind.
local maps, G, R, danger, crate
local function me() return player():K2_GetActorLocation() end
local function put(c, r, z) player():K2_SetActorLocation(maps.at(c, r, z or 66), false, {}, true) end
-- every place comes from the plan (G.map), so the test survives a new layout
local function by(q, dc, dr, up) return maps.at(q[1] + (dc or 0), q[2] + (dr or 0), up or 66) end
local function stand(q, dc, dr, z) put(q[1] + (dc or 0), q[2] + (dr or 0), z) end
local function count() local n = 0 for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 1 or z.ZombieState == 2 then n = n + 1 end end return n end
local function errors() local t = {} for k, v in pairs(zcore.bus.errors) do t[#t+1] = k .. " x" .. v end return t end
step(function() local r = zc_load({"graves"}) for k, v in pairs(r.failed or {}) do check(false, "pack loads", tostring(v)) end maps, danger = zcore.maps, zcore.danger maps.choose("graves") end)
wait_for(function() return maps.live and maps.live.ready end, 120, "the map is built")
step(function() G = maps.defs.graves.G R = G.R end)
wait_for(function() return R.ready end, 60, "its features are built")
step(deploy) wait_for(mission_ready, 60, "mission started")
step(function() god(true) zc_guns(false) check(me().X > 40000, "landed in the park", me().X) check(maps.here() == "graves", "maps.here()") end) wait(8) shot("landed")
step(function() check(count() > 0, "zombies come", count()) end)
-- run about for 60 s: never off the map. (How far he gets is only noted: a crowd can hold the unarmed test player. Whether the MAP holds him: see the empty walk below)
step(function() track = {far = 0, z0 = 1e9, z1 = -1e9, at = me()} run_about(true, 15, 1)
  probe = LoopInGameThreadAfterFrames(10, function() local l = me() if not G.flying(player()) then track.z0, track.z1 = math.min(track.z0, l.Z), math.max(track.z1, l.Z) end
    track.far = track.far + math.sqrt((l.X - track.at.X) ^ 2 + (l.Y - track.at.Y) ^ 2) track.at = l end) end)
wait(60) step(function() run_about(false) CancelDelayedAction(probe) note("walked", math.floor(track.far)) note("heights", {math.floor(track.z0), math.floor(track.z1)})
  check(track.z0 > 30 and track.z1 < 160, "never fell off or climbed a roof", track.z0) end)
-- the empty walk: nobody else on the map, ten places, 5 s each: does the map itself ever hold him?
for i, q in ipairs({{8.4, 13.2}, {14.4, 10.7}, {4.2, 10.9}, {7.6, 15.4}, {9, 11.4}, {3, 7.8}, {15, 7.8}, {5.8, 3.9}, {12.2, 3.9}, {9.9, 6.9}}) do
  step(function() zombies.natural = false zc_quiet(true) put(q[1], q[2]) halt = {at = me(), t = os.clock(), most = 0} run_about(true, 7, 1)
    probe = LoopInGameThreadAfterFrames(3, function() local l = me() if G.flying(player()) or G.flat(l, halt.at) > 60 then halt.at, halt.t = l, os.clock() else halt.most = math.max(halt.most, os.clock() - halt.t) end end) end) wait(5)
  step(function() run_about(false) CancelDelayedAction(probe) check(halt.most < 2.5, "the map lets him go at " .. q[1] .. "/" .. q[2], halt.most) end)
end
step(function() zombies.natural = true end)
-- open graves
step(function() zc_quiet(true) for _, p in ipairs(R.pits) do p.rest, p.wake = 0, 0 end stand(G.map.pits[1]) end) wait(.6) step(function() check(G.flying(player()), "a grave swallows the player") end)
wait(3) step(function() local a, b = me(), by(G.map.pits[1]) check(G.flat(a, b) > 350 and a.Z > 40 and a.Z < 110, "and another one spits him out", {math.floor(a.X), math.floor(a.Y), math.floor(a.Z)}) check(player().CharacterMovement.MovementMode == 1, "he can walk again") end)
step(function() stand(G.map.pits[2], .9, 1.1) for _, p in ipairs(R.pits) do p.rest, p.wake = 0, 0 end local q = R.pits[2].at sunk = zombies.spawn("graves_bones", {X = q.X, Y = q.Y, Z = 66}) end) wait(2.6)
step(function() local q = R.pits[2].at check(sunk and (not sunk.z:IsValid() or sunk.dead or sunk.gone or G.flat(sunk.pos(), q) > 150), "zombies fall in too") end) wait(2)
-- who lives here
for _, t in ipairs({"bones", "ghost", "hand", "coffin", "scarecrow", "bog"}) do
  step(function() zc_quiet(true) put(9.6, 13.4) rec = zombies.spawn("graves_" .. t, maps.at(7.6, 13.0, 66)) check(rec, t .. " comes") started = rec and G.flat(rec.pos(), me()) end) wait(4)
  step(function() if rec and not rec.gone then note(t, {hp = rec.hp() and math.floor(rec.hp()), before = math.floor(started), now = math.floor(G.flat(rec.pos(), me()))}) check(G.flat(rec.pos(), me()) < started, t .. " walks up to the player") end end)
  step(function() if rec and not rec.gone then local a = rec.pos() if G.flat(a, me()) < 260 then player():K2_SetActorLocation({X = a.X - 320, Y = a.Y, Z = a.Z}, false, {}, true) end zombies.kill(rec, "normal") end end) wait(1) shot("dead_" .. t) wait(t == "bones" and 2.6 or 1.6)
  if t == "bones" then step(function() local n = 0 for _, q in ipairs(zombies.live) do if q.type == "graves_bones" and not q.dead and q.def.again == 1 then n = n + 1 end end check(n == 1, "bones puts himself together again", n) end) end
end
-- swamp
step(function() zc_quiet(true) check(#R.swamps == #G.map.swamps, "every swamp is there") stand(G.map.eyes[2], .3, 0, 66) check(G.in_swamp(me()) == 2, "standing in the second swamp", me().Z) stand(G.map.eyes[1], -.3, 0, 66) check(G.in_swamp(me()) == 1, "standing in the first swamp", me().Z) G.arm_now(me()) end) wait(1.5) shot("arm") wait(3)
-- the skull itself. The clocks are held, so that nothing starts on its own in between
local K local function hold() K = G.state() K.cry.next, K.crack.next, K.jaw.next, K.old.next, K.hearse.next = 999, 999, 999, 999, 999 local c = G.clocks() if G.big ~= "bell" then c.bell.left = 150 end c.rod.next = 999 end
local function free() wait_for(function() return not G.big end, 25, "one big thing at a time") step(hold) end
local function health() return player().CurrentHealth end
local function guests(list, kind) hit = {} for i, q in ipairs(list) do hit[i] = zombies.spawn(kind or "graves_scarecrow", maps.at(q[1], q[2], 66)) if hit[i] then G.speed(hit[i].z, "test", .02) end end end
local function gone() local n = 0 for _, h in pairs(hit) do if h.dead or h.gone or not h.z:IsValid() then n = n + 1 end end return n end
-- whoever is held (dancing, swallowed, slowed) must stay held while he climbs out and afterwards
step(function() hold() zc_quiet(true) god(true) put(8.4, 13.4) guests({{7.0, 12.9}, {7.4, 12.9}, {7.8, 12.9}, {8.2, 12.9}, {8.6, 12.9}, {9.0, 12.9}}) for _, h in pairs(hit) do h.from = h.pos() end end) wait(6)
step(function() local far = 0 for _, h in pairs(hit) do if h.z:IsValid() and h.z.ZombieState == 2 then far = math.max(far, G.flat(h.pos(), h.from)) end end check(#hit == 6 and far < 40, "held zombies stay held", far) end)
step(function() zc_quiet(true) hold() god(false) check(#K.eyes == 2 and #K.jaw.teeth == #G.map.teeth, "eyes and teeth are there") put(4.2, 10.9) end) wait(1.2)
step(function() left = {K.eyes[1].x, K.eyes[1].y} put(9.6, 6.9) end) wait(1.2) step(function() check(K.eyes[1].y - left[2] > 150 and K.eyes[1].x > left[1] + 60, "the eyes follow the player", {K.eyes[1].x, K.eyes[1].y}) blinks = 0 last = 0 seen = LoopInGameThreadAfterFrames(1, function() local f = K.eyes[1].frame if f >= 5 and last < 5 then blinks = blinks + 1 end last = f end) end)
wait(9) step(function() CancelDelayedAction(seen) check(blinks >= 1, "and blink", blinks) end)
free() step(function() player().CurrentHealth = player().MaxHealth put(5.7, 10.3) guests({{6.2, 9.9}, {6.0, 10.6}, {6.4, 10.2}}) hp = health() G.cry_now() end) wait(1) step(function() check(K.busy == nil or G.state().busy == "cry", "an eye gets wet") check(health() == hp, "a warning does not hurt", health()) end)
wait(3.4) step(function() check(health() < hp and health() > hp - 40, "the wave hits the player a little", hp .. " -> " .. health()) check(gone() >= 2, "and washes zombies away", gone()) end) wait(2.5)
step(function() check(G.state().busy == nil, "it stops crying") hold() zc_quiet(true) player().CurrentHealth = player().MaxHealth put(8.7, 4.7) guests({{8.75, 4.55}, {9.0, 5.1}, {9.3, 5.5}, {9.0, 3.1}, {9.1, 3.2}}) hp = health() G.crack_now() end) wait(2)
step(function() check(G.state().busy == "crack" and not G.flying(player()), "the crack warns first") end) wait(2)
step(function() check(G.flying(player()), "then it swallows the player") hp = health() note("swallowed", #K.crack.belly) check(#K.crack.belly >= 3, "and zombies", #K.crack.belly) end) wait(3.2)
step(function() local c, r = G.plan(me()) check(G.sneezed == 1 and r > 12.4 and r < 14.2 and not G.flying(player()) and me().Z > 40 and me().Z < 120, "the nose sneezes him into the mouth", {c, r, me().Z}) check(player().CharacterMovement.MovementMode == 1, "he can walk") check(health() > hp - 20, "in the skull nobody bites him", {hp, health()}) end) wait(2.3)
step(function() zc_quiet(true) check(G.state().busy == nil, "the crack is shut again") hold() player().CurrentHealth = player().MaxHealth hp = health() put(8.9, 13.2) guests({{7.6, 13.2}, {10.2, 13.3}, {10.8, 13.0}, {7.0, 12.9}, {9.4, 13.7}}) G.jaw_now() end) wait(3)
step(function() check(G.state().busy == "jaw" and health() == hp, "the teeth chatter first", health()) end) wait(2)
step(function() check(G.bitten == 1 and health() < hp and health() > hp - 80, "the bite hurts, but does not kill", {hp, health()}) check(gone() >= 4, "zombies between the teeth burst", gone()) end) wait(2.2)
step(function() local c, r = G.plan(me()) check((r < 11.7 or r > 14.9) and me().Z < 120, "he is spat out over the teeth", {c, r}) local t = K.jaw.teeth[1] check(math.abs(t.toy.x - t.at.X) < 1 and G.state().busy == nil, "the mouth is open again") check(math.abs(t.box:K2_GetComponentLocation().X - t.bx.X) < 1, "with its walls") end)
step(function() zc_quiet(true) put(9, 13.4) hold() coffins = 0 for _, z in ipairs(zombies.live) do if z.type == "graves_coffin" then coffins = coffins + 1 end end G.hearse_now() end) wait(3) shot("hearse") wait(6)
step(function() local n = 0 for _, z in ipairs(zombies.live) do if z.type == "graves_coffin" then n = n + 1 end end check(n > coffins, "the hearse loses a coffin over the gate", n) zc_quiet(true) put(6.3, 3.4) K.old.next = 0 before = #zombies.live end) wait(3)
step(function() local new = 0 for _, z in ipairs(zombies.live) do if not z.dead and z.age < 2.6 then new = new + 1 end end check(new >= 1, "an old grave opens", new .. " new, " .. before .. " before") hold() god(true) end)
-- rod, pumpkin
step(function() zc_quiet(true) stand(G.map.rod, -1.6, 1.4) hit = {} for i = 1, 4 do hit[i] = zombies.spawn("graves_bog", by(G.map.rod, -.5 + (i % 2) * 1, .4 + i * .06)) if hit[i] then G.speed(hit[i].z, "test", .02) end end G.rod_now() end) wait(4.4) shot("rod") wait(1.5)
step(function() note("rod", tostring(#hit)) local n = 0 for _, h in pairs(hit) do if h.dead or h.gone then n = n + 1 end end check(n >= 2, "lightning kills who stands there", n) end)
step(function() stand(G.map.bombs[2], -1, 1) check(R.bombs[2].live, "a pumpkin stands there") player():SR_KillProp(R.bombs[2].a) end) wait(1) step(function() check(not R.bombs[2].live, "it goes off like a barrel") end)
-- midnight
step(function() UEHelpers.GetGameModeBase().SpawningEnabled = true end) wait(4) step(function() G.midnight_now() end) wait(10) shot("midnight") step(function() check(G.midnight and G.midnight.dance, "midnight: they dance") end)
wait(12) step(function() check(G.midnight and not G.midnight.dance, "the song is over") end) wait(24) step(function() check(not G.midnight, "midnight ends") for _, e in pairs(G.Z) do check(not e.mesh, "nobody keeps dancing") break end end)
-- the crypt
step(function() zc_quiet(true) stand(G.map.crypt, 0, .6) end) wait(3) step(function() check(player() and (G.stiffs or 0) == 0, "the gate is shut") end)
step(function() local c = R.organ note("crypt", tostring(c ~= nil)) for i = 1, 14 do zcore.bus.emit("kill", {z = player(), type = "test"}, "normal") end end) wait(3) shot("crypt") step(function() check(G.stiffs == 1, "a fight later it is open", tostring(G.stiffs)) end)
-- crates: the one in the crypt, by walking in
step(function() zc_quiet(true) for _, c in ipairs(FindAllOf("WeaponCrate") or {}) do if c:IsValid() and G.flat(c:K2_GetActorLocation(), by(G.map.crypt, 0, .07)) < 130 then crate = c end end
  if not crate then crate = UEHelpers.GetGameModeBase().CrateArray[1] end stand(G.map.crypt, 0, .85) local l = crate:K2_GetActorLocation()
  walk = LoopInGameThreadAfterFrames(1, function() local a = me() player():AddMovementInput({X = l.X - a.X, Y = l.Y - a.Y, Z = 0}, 1, true) end) end)
wait_for(function() return crate.IsEmpty end, 10, "the crate in the crypt opens") shot("crate") step(function() CancelDelayedAction(walk) end)
-- die, come home, nothing left behind
step(function() UEHelpers.GetGameModeBase().SpawningEnabled = true put(9, 13.4) god(false) player().CurrentHealth = 1 end) wait_for(function() return player().IsDead end, 60, "died")
wait_for(function() return zcore.bus.in_town and town_ready() end, 60, "home again") wait(1)
step(function() check(me().X < 20000, "in the real town", me().X) check(#zcore.danger.live == 0, "no warnings left behind", #zcore.danger.live) check(crate.TriggerSphere:GetCollisionEnabled() ~= 0, "the crate works again") maps.choose(nil) check(not maps.live, "the map is gone") end) wait(1)
step(function() local bad = errors() note("errors", bad) check(#bad == 0, "no errors", #bad) check(not R.ready, "features stopped") end)
