-- Is every ranged attack fair?     python tools/ztest.py run tests/packs/fair.lua --mode null --start town --timeout 1000
-- A test player sees a warning, needs 0.45 s to react, then walks out of the shape by the shortest way. Each attacker tries
-- from close and from farther off. First the player stands still (so we know the attacks really come), then dodges.
local REACT = .45
local TYPES = {"area52_cow", "carnival_strongman", "frost_snowman", "frost_skier", "beach_surfer", "beach_tourist", "graves_coffin",
  "graves_bog", "freaks_mower", "freaks_grill", "freaks_couch", "freaks_baby", "freaks_paperboy", "freaks_mailbox"}
local TRIES = {320, 540}
local D, S, M, home, real, bot
local hits, came, seen = 0, 0, {}
local function me() return player():K2_GetActorLocation() end
local function errors() local e = {} for k, v in pairs(zcore.bus.errors) do e[#e+1] = k .. " x" .. v end return e end

-- which way out of a shape, from where the player stands
local function way_out(s, p)
  local x, y = p.X - s.at.X, p.Y - s.at.Y
  if s.length or s.degrees then
    local a = math.rad(s.yaw)
    local side = y * math.cos(a) - x * math.sin(a)
    local k = side >= 0 and 1 or -1
    return -math.sin(a) * k, math.cos(a) * k
  end
  local d = math.sqrt(x * x + y * y)
  if d < 1 then return 0, 1 end
  return x / d, y / d
end
local function frame()
  local p = me()
  local dx, dy = 0, 0
  for _, h in ipairs(D.live) do
    if h.s and h.s.at then
      if not seen[h] then seen[h] = bus.now came = came + 1 end
      if bot and bus.now - seen[h] >= REACT and D.inside(h.s, p, 45) then local x, y = way_out(h.s, p) dx, dy = dx + x, dy + y end
    end
  end
  if dx ~= 0 or dy ~= 0 then player():AddMovementInput({X = dx, Y = dy, Z = 0}, 1, true) end
end

step(function()
  local r = zc_load({"area52", "carnival", "frost", "beach", "graves", "freaks"})
  check(next(r.failed) == nil, "packs load", next(r.failed) and select(2, next(r.failed)))
  M = r.loaded.freaks.freaks
  S = zcore.beach
  zc_quiet(true) zcore.maps.choose("beach")
end)
wait_for(function() return zcore.maps.live and zcore.maps.live.ready and S.ready end, 60, "map built")
step(deploy) wait_for(mission_ready, 60, "mission started")
step(function()
  D = zcore.danger
  zcore.zombies.natural = false zc_quiet(true) zc_guns(false) god(true)
  S.natives.raid = bus.now + 9999 S.sea.auto = false
  local q = S.at(S.plan.sand[1], S.plan.sand[2], 100)
  player():K2_SetActorLocation(q, false, {}, true)
end)
wait(3)
step(function() local l = me() home = {X = l.X, Y = l.Y, Z = l.Z} end)

-- the rules themselves
step(function()
  local at = zc_ahead(500)
  check(D.turn(at, 5) == true, "a creature in view may attack")
  check(D.turn(at, 5) == false, "not two at the same moment")
end)
wait(1) step(function() check(D.turn(zc_ahead(500), 5) == true, "a second one a moment later") end)
wait(1) step(function() check(D.turn(zc_ahead(500), 5) == false, "never a third") end)
wait(5) step(function() check(D.turn({X = home.X + 6000, Y = home.Y, Z = home.Z}, 2) == false, "not from out of sight") end)
step(function()
  god(false)
end)
wait(.3)
step(function()
  local p = player()
  p.CurrentHealth = p.MaxHealth
  local before = p.CurrentHealth
  check(D.hurt(p, 500, {}) == true, "a big hit lands")
  local took = before - p.CurrentHealth
  check(took > 0 and took <= p.MaxHealth * D.MOST_HIT + 1, "but never takes more than a fifth", took .. " of " .. p.MaxHealth)
  check(D.hurt(p, 20, {}) == false, "no second hit straight after")
  check(D.turn(zc_ahead(500), 2) == false, "no new attack straight after a hit")
  p.CurrentHealth = p.MaxHealth
  god(true)
end)
wait(1.7) step(function() check(D.turn(zc_ahead(500), .1) == true, "then they may again") end)

step(function()
  real = D.hurt
  D.hurt = function(p, damage, o)
    local landed = real(p, damage, o)
    if landed and damage and damage > 0 and not (o and o.dot) then hits = hits + 1 end
    return landed
  end
  bus.on("frame", frame)
end)

local results = {}
for _, dodge in ipairs({false, true}) do
  for _, name in ipairs(TYPES) do
    local total, attacked, rec = 0, 0, nil
    for _, far in ipairs(TRIES) do
      local from_hits, from_came, from_eyes, from_pause
      step(function()
        bot = dodge
        zc_quiet(true) D.clear() seen = {}
        player():K2_SetActorLocation(home, false, {}, true)
        from_hits, from_came, from_eyes, from_pause = hits, came, S.natives.blinded or 0, 0
      end)
      wait(1.8)                                             -- the breather and the turns of the last one run out
      step(function()
        rec = zcore.zombies.spawn(name, zc_ahead(far), {level = 5, alone = true, hide = false})
        check(rec, name .. " appears at " .. far)
        if rec then local d = rec.data d.next, d.cd, d.milk, d.cool = 0, 0, 0, 0 end
        M.paused = M.paused or {}
      end)
      local paused = false
      for _ = 1, 19 do
        wait(.25)
        step(function() if #M.paused > 0 then paused = true end end)
      end
      step(function()
        local n = hits - from_hits + ((S.natives.blinded or 0) - from_eyes) + (paused and 1 or 0)
        total, attacked = total + n, attacked + (came - from_came > 0 and 1 or 0)
        if rec and rec.z:IsValid() and rec.z.ZombieState == 2 then rec.z:ReturnToPool() end
      end)
    end
    step(function()
      local k = results[name] or {}
      results[name] = k
      if dodge then
        k.dodging = total
        note(name, ("standing still: %d attacks seen, %d hits; dodging: %d attacks seen, %d hits"):format(k.came or 0, k.still or 0, attacked, total))
        check(total == 0, name .. " can be dodged", total .. " hits")
        check(attacked > 0, name .. " attacked the dodging player", attacked)
      else k.still, k.came = total, attacked end
    end)
  end
end
step(function() D.hurt = real local e = errors() check(#e == 0, "no errors", table.concat(e, " | ")) end)
