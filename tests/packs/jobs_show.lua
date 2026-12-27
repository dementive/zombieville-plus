-- Pictures and clips of jobs and challenges being played by a stand-in player.
-- Run with --mode hidden --start mission --timeout 560      (JOBS_ONLY = {flags = true} in front of it: just that scene)
-- a stand-in for a real player: walk(pos or function) walks like with the keys, bot(true) shoots whoever comes close
function walk(p) WALK = p end
function bot(on, slot, reach) BOT, BOT_S, BOT_R = on, slot or 0, reach or 520 end
function setup(packs)
  WALK, BOT = nil, false
  zc_load(packs or {"jobs"})
  M = zcore.missions
  local t, turn, stuck = 0, 0, 0
  bus.on("tick", function(dt)
    local p = player()
    local l = p:K2_GetActorLocation()
    local at = type(WALK) == "function" and WALK() or WALK
    if type(at) == "table" then
      local dx, dy = at.X - l.X, at.Y - l.Y
      local r = math.sqrt(dx * dx + dy * dy)
      local v = p:GetVelocity()
      stuck = r > 40 and v.X * v.X + v.Y * v.Y < 3000 and stuck + dt or math.max(0, stuck - dt * .5)
      if stuck > .5 then turn, stuck = (turn == 0 and 1.3 or -turn), -.6 end
      if stuck == 0 then turn = 0 end
      local a = math.atan(dy, dx) + turn
      if r > 25 then p:AddMovementInput({X = math.cos(a), Y = math.sin(a), Z = 0}, 1, true) end
    end
    t = t - dt
    if BOT and t <= 0 then
      t = .14
      local b, br
      for _, z in ipairs(M.living()) do local q = M.dist(z:K2_GetActorLocation(), l) if q < (br or BOT_R) then b, br = z, q end end
      if b then pcall(zc_shoot, BOT_S, b) end
    end
  end, "bot")
  return {f = zcore.packs.failed, e = bus.errors}
end
-- play(id, ...): these jobs are active; earlier ones count as done
function play(...)
  local s = M.saved()
  for _, a in ipairs(M.active()) do M.give_up(a) end
  for _, id in ipairs(M.list) do s.done[id] = 1 end
  for _, id in ipairs({...}) do s.done[id] = nil local ok, why = M.take(id) if not ok then return id .. ": " .. tostring(why) end end
  local r = {} for id, j in pairs(M.run) do r[id] = j.live or false end
  return r
end
function J1() for _, j in pairs(M.run) do return j end end
function info() local v = player():GetVelocity() local o = {} for id, j in pairs(M.run) do o[id] = {j.live, j.have, j.want, j:label()} end return {jobs = o, speed = math.floor(math.sqrt(v.X * v.X + v.Y * v.Y)), n = #M.living(), e = bus.errors, hp = player().CurrentHealth, dead = player().IsDead} end
function near_it(p, d) -- stand d away from a point where the way is free
  for i = 0, 11 do local a = i * .52 local x, y = p.X - math.cos(a) * d, p.Y - math.sin(a) * d
    if M.ground(x, y, 40) and M.clear_line({X = x, Y = y, Z = p.Z + 60}, {X = p.X, Y = p.Y, Z = p.Z + 60}) then player():K2_SetActorLocation({X = x, Y = y, Z = (M.ground(x, y) or 0) + 62}, false, {}, true) return true end end
  player():K2_SetActorLocation({X = p.X - d, Y = p.Y, Z = p.Z + 62}, false, {}, true)
end

setup()
god(true)
wait_for(function() return M.started end, 12, "the mission")
local GMB = function() return UEHelpers.GetGameModeBase() end
local only = JOBS_ONLY
local function scene(name, secs, prepare, before) -- prepare() sets it up; then `before` seconds pass; then the film runs
  if only and not only[name] then return end
  step(function() zc_quiet(true) WALK, BOT = nil, false zc_guns(true) player().CurrentHealth = player().MaxHealth prepare() end)
  wait(before or .4)
  clip(name, secs)
  step(function() note(name, info()) end)
end
local function open_ways() -- this stand-in cannot walk around fences like a real player, so for the films everything lies in the open
  local real = M.spot
  if M.open_ways then return end
  M.open_ways = true
  M.spot = function(o) o = o or {} local from, q = o.from or M.my_pos(), nil
    local o2 = {} for k, v in pairs(o) do o2[k] = v end o2.min, o2.max = math.min(o.min or 500, 700), math.min(o.max or 1100, 1090)
    for _ = 1, 25 do q = real(o2) if q and M.clear_line(from, q) then return q end end
    return real(o) end
end
step(open_ways)
local function at_thing() local d = J1() and J1().data if not d then return nil end return d.at or d.cart and d.cart.pos end
local function circle(r, speed) return function() local a = at_thing() local t = bus.now * (speed or .5) return a and {X = a.X + math.cos(t) * r, Y = a.Y + math.sin(t) * r} end end

scene("wagon", 11, function() play("jobs_gus2") near_it(J1().data.cart.pos, 260) local j = J1() walk(function() return not j.over and (j.data.held and j.data.goal or j.data.cart.pos) or nil end) bot(true, 0, 330) M.horde(4, {min = 500, max = 800}) end)
scene("truck", 11, function() play("jobs_penny2") near_it(J1().data.at, 330) GMB().SpawningEnabled = true walk(circle(270, .45)) bot(true, 0, 330) end, 5)
scene("cats", 9, function() play("jobs_mabel1") local j = J1() near_it(j.data.out[1].pos, 420) walk(function() local t = j.data.out[1] return not j.over and t and t.ok() and t.pos or nil end) end)
scene("photo", 9, function() zc_guns(false) play("jobs_rex3") J1().data.wait = .1
  local done
  bus.every(.2, function() -- as soon as she stands there: go close, look at her, press the button
    local j = J1() local r = j and j.data.rec
    if done or not r or r.z.ZombieState ~= 2 then return end
    local a, b = M.my_pos(), r.pos()
    local y = math.deg(math.atan(b.Y - a.Y, b.X - a.X)) player().desiredFacing = {Pitch = 0, Yaw = y, Roll = 0} player():K2_SetActorRotation({Pitch = 0, Yaw = y, Roll = 0}, false)
    if M.dist(a, b) > 380 then walk(b) return end
    walk(nil) done = true
    bus.after(.3, function() M.kinds.photo.action(j, j.goal) check(j.won, "the photo is taken") end)
  end)
end, 2.2)
scene("bertha", 11, function() play("jobs_bertha") J1().data.wait = 1.2 bus.after(5, function() bot(true, 0, 1100) end) walk(function() local j = J1() local r = j and j.data.rec if not r or r.dead or not r.z:IsValid() then return nil end local a, b = M.my_pos(), r.pos() local d = math.max(M.dist(a, b), 1) if d > 650 then return nil end return {X = a.X + (a.X - b.X) / d * 400, Y = a.Y + (a.Y - b.Y) / d * 400} end) end)
scene("mayor", 10, function() play("jobs_mayor") J1().data.wait = 1 bus.after(6, function() bot(true, 0, 900) end) end)
scene("explosion", 5, function() play("jobs_rex5")
  local l, best = M.my_pos(), 0
  for i = 0, 15 do local a = i * .3927 local ok = true for d = 100, 1100, 100 do if not M.ground(l.X + math.cos(a) * d, l.Y + math.sin(a) * d, 50) then ok = false break end end if ok then best = a break end end
  local c, s = math.cos(best), math.sin(best)
  player():K2_SetActorRotation({Pitch = 0, Yaw = math.deg(best), Roll = 0}, false) player().desiredFacing = {Pitch = 0, Yaw = math.deg(best), Roll = 0}
  local barrel = zcore.maps.place("ExplosiveBarrel", {X = l.X + c * 60, Y = l.Y + s * 60 + 130, Z = 0}, 0)
  M.horde(4, {at = {X = l.X, Y = l.Y, Z = l.Z}, min = 90, max = 190})
  bus.after(1.8, function() walk({X = l.X + c * 2500, Y = l.Y + s * 2500}) end)
  bus.after(2.7, function() player():SR_KillProp(barrel) end)
end, 1.2)
scene("party", 9, function() play("jobs_quibble3") for _ = 1, 6 do local q = M.spot{min = 350, max = 650} zombies.spawn("jobs_pinata", {X = q.X, Y = q.Y, Z = q.Z + 60}) end GMB().SpawningEnabled = true bus.after(2.5, function() bot(true, 0, 420) end) end)
scene("flags", 8, function() play("jobs_bob1") walk(function() local j = J1() return j and j.data.at end) end)
scene("treasure", 9, function() play("jobs_peg1") near_it(J1().data.at, 900) local j = J1() walk(function() return not j.over and j.data.at or nil end) end)
scene("cake", 9, function() play("jobs_mabel6") near_it(J1().data.cart.pos, 240) local j = J1() walk(function() return not j.over and (j.data.held and j.data.goal or j.data.cart.pos) or nil end) bot(true, 0, 420) M.horde(5, {min = 500, max = 800}) end)
scene("fridge", 9, function() play("jobs_mabel5") near_it(J1().data.at, 260) GMB().SpawningEnabled = true walk(circle(240, .4)) bot(true, 0, 300) end, 5)
scene("generator", 9, function() play("jobs_bob5") near_it(J1().data.cart.pos, 240) local j = J1() walk(function() return not j.over and (j.data.held and j.data.goal or j.data.cart.pos) or nil end) bot(true, 0, 330) M.horde(6, {min = 500, max = 800}) end)

-- challenges: they start with a mission, so the mission starts again for each
local function dare(name, secs, list, extra)
  scene("dare_" .. name, secs, function()
    play() bus.emit("mission_end") bus.in_mission = true
    for _, id in ipairs(M.mod_list) do M.switch(id, false) end
    for _, id in ipairs(list) do M.switch(id, true) end
    bus.emit("mission") GMB().SpawningEnabled = true
    local t = 0 walk(function() local p = M.my_pos() t = t + .012 return {X = p.X + math.cos(t) * 200, Y = p.Y + math.sin(t) * 200} end) bot(true, 0, 300)
    bus.after(1.5, function() M.horde(8, {min = 400, max = 750}) end)
    if extra then extra() end
  end, 4)
end
dare("big_head", 8, {"big_head"})
dare("disco", 8, {"disco"})
dare("lava_tiny", 9, {"floor_lava", "tiny"}, function() walk(nil) bus.after(6, function() walk(function() local p = M.my_pos() return {X = p.X - 200, Y = p.Y + 60} end) end) end)
dare("boom_gravity", 9, {"boom_town", "low_gravity"})
dare("lights_out", 7, {"lights_out"})
step(function() bus.emit("mission_end") for _, id in ipairs(M.mod_list) do M.switch(id, false) end local n = 0 for k, v in pairs(bus.errors) do n = n + 1 note("error " .. n, k) end equal(n, 0, "no errors") end)
