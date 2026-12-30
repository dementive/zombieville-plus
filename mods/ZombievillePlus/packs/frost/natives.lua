-- The natives of Mount Kill-a-man-jaro. Bodies and animations: art/creature_src/frost.py.
--   frost_snowman   takes off his own head and throws it, walks on without it, grows a new one
--   frost_skier     gets into the tuck, marks a line and shoots down it; if he misses he falls over his skis
--   frost_penguin   never alone, slides on the belly, twice as fast on the pond
--   frost_ginger    loses an arm, the other arm, then a leg, and hops on
--   frost_boney     falls off the chair lift and puts himself together
local zcore, pack, F = ...
local bus, zombies, fx, danger, creatures = zcore.bus, zcore.zombies, zcore.fx, zcore.danger, zcore.creatures
local ID, WHITE = F.L.id, {{.80, .90, 1}, {.60, .74, .95}, {.95, .98, 1}}
local rad, deg, sin, cos, atan, sqrt, max, min, rnd = math.rad, math.deg, math.sin, math.cos, math.atan, math.sqrt, math.max, math.min, math.random
local function art(n) return pack.art("creatures/" .. n) end
local function find(rec, name)
  for i, p in ipairs(rec.creature.d.parts) do if p.name:sub(1, #name) == name then return rec.creature.parts[i] end end
  error(rec.type .. " has no part called " .. name)          -- loudly: a snowman that keeps the head he threw was not noticed for hours
end
local function show(rec, name, on) local c = find(rec, name) if c and c:IsValid() then c:SetVisibility(on, false) end end
local function puff(at, n, size, speed) fx.burst(at, {shape = {"smoke", "puff2"}, soft = true, fade = true, alpha = .85, glow = 1.9, colors = WHITE, count = n or 8, clump = 4, size = size or {24, 50}, speed = speed or {90, 240}, up = .7, gravity = 260, drag = 3, life = {.4, .8}, grow = .4}) end
F.puff = puff
-- hold(rec, speed): how fast this zombie may walk from now on; nil gives its own speed back
local function hold(rec, v)
  local cm, d = rec.z.CharacterMovement, rec.data
  if v then d.walk = d.walk or cm.MaxWalkSpeed cm.MaxWalkSpeed = v elseif d.walk then cm.MaxWalkSpeed = d.walk d.walk = nil end
end

---------------------------------------------------------------- the snowman
local HEAD = pack.art("map/frost_snowhead")
zombies.define("frost_snowman", {base = "Basic", creature = art("frost_snowman"), maps = {ID}, chance = .18, health = 1.7, damage = 1.2, speed = .85, money = 1.6,
  on_spawn = function(rec) rec.data.cd = .3 + rnd() * .9 rec.creature.soft = .6 end,
  on_tick = function(rec, dt)
    local d, h = rec.data, rec.creature
    d.cd = d.cd - dt
    if d.act then
      d.t = d.t + dt
      if d.act == "throw" then
        hold(rec, 5)
        if not d.thrown and d.t > .80 then
          d.thrown = true
          local p, r = danger.nearest(rec.pos())
          local a = creatures.part(h, "head") or rec.pos()
          a.Z = max(a.Z, rec.pos().Z + 70)
          if p then
            local q, v = p:K2_GetActorLocation(), p:GetVelocity()
            local secs = .75 + min(r, 1100) / 2200
            danger.lob{model = HEAD, from = a, to = {X = q.X + v.X * secs * .45, Y = q.Y + v.Y * secs * .45, Z = q.Z}, secs = secs, height = 170 + r * .16, spin = 520, radius = 120, damage = 17, push = 420, by = rec, trail = "frost", owner = "frost",
              on_land = function(at) puff(at, 20, {30, 64}, {160, 420}) fx.burst(at, {solid = pack.art("map/frost_chunk_snow"), count = 6, size = {.16, .34}, speed = {180, 420}, up = 1.4, gravity = 1100, life = .9, floor = at.Z, bounce = .3}) F.snd("SnowballHit", at) end}
          end
          show(rec, "head", false)
        end
        if d.t > 1.3 then d.act, d.t, d.cd = "bald", 0, 5 hold(rec, nil) end
      elseif d.act == "bald" and d.t > 4.5 then
        d.act, d.t = "grow", 0
        show(rec, "head", true) creatures.play(h, "regrow")
      elseif d.act == "grow" and d.t > .8 then d.act = nil d.cd = 3 + rnd() * 3 end
      return
    end
    if d.cd <= 0 then
      d.cd = .4
      local _, r = danger.nearest(rec.pos())
      if r and r > 240 and r < 900 and not rec.z.Attacking and danger.turn(rec.pos(), 2.2) then d.act, d.t, d.thrown = "throw", 0, false creatures.play(h, "throw") end
    end
  end,
  on_death = function(rec)
    hold(rec, nil)
    puff(rec.pos(), 16, {30, 60}, {120, 320})
  end,
  on_gone = function(rec) if rec.z:IsValid() then hold(rec, nil) end end})

---------------------------------------------------------------- the skier
local function glide(rec, on)                                -- nothing slows him down, nothing turns him
  local cm, d = rec.z.CharacterMovement, rec.data
  if on and not d.old then
    d.old = {cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.bUseControllerDesiredRotation}
    cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.bUseControllerDesiredRotation = 0, 0, 0, false
  elseif not on and d.old then
    cm.GroundFriction, cm.BrakingDecelerationWalking, cm.MaxAcceleration, cm.bUseControllerDesiredRotation = d.old[1], d.old[2], d.old[3], d.old[4]
    d.old = nil
  end
end
local RUN = 1000
zombies.define("frost_skier", {base = "Fast", creature = art("frost_skier"), maps = {ID}, chance = .22, health = 1.1, damage = 1, speed = .95, money = 1.6,
  on_spawn = function(rec) rec.data.cd = .2 + rnd() * .7 end,
  on_tick = function(rec, dt)
    local d, h, z = rec.data, rec.creature, rec.z
    d.cd = d.cd - dt
    if not d.act then
      if d.cd > 0 then return end
      d.cd = .3
      local p, r = danger.nearest(rec.pos())
      if not r or r < 340 or r > 850 or z.Attacking or not danger.turn(rec.pos(), 2.2) then return end
      d.act, d.t, d.hit = "aim", 0, false
      hold(rec, 5) creatures.play(h, "tuck")
      local at, q = rec.pos(), p:K2_GetActorLocation()
      d.yaw = deg(atan(q.Y - at.Y, q.X - at.X))
      d.lane = danger.warn({at = at, yaw = d.yaw, length = RUN, width = 120}, 1.15, {owner = "frost", aim = function(s, w)
        if w.t < .4 and p:IsValid() and rec.z:IsValid() then local a, b = rec.pos(), p:K2_GetActorLocation() d.yaw = deg(atan(b.Y - a.Y, b.X - a.X)) s.yaw = d.yaw s.at.X, s.at.Y = a.X, a.Y end
      end})
      return
    end
    d.t = d.t + dt
    local a = rad(d.yaw)
    if d.act == "aim" then
      if d.t > 1.15 then
        d.act, d.t, d.from = "run", 0, rec.pos()
        hold(rec, 1250) glide(rec, true) F.snd("Whoosh", rec.pos())
      end
    elseif d.act == "run" then
      z.CharacterMovement.Velocity = {X = cos(a) * 1200, Y = sin(a) * 1200, Z = 0}
      z:K2_SetActorRotation({Pitch = 0, Yaw = d.yaw, Roll = 0}, false)
      local q = rec.pos()
      local o = d.lane.s.at                                       -- the game pulls him towards you: he stays in the lane he painted
      local side = (q.Y - o.Y) * cos(a) - (q.X - o.X) * sin(a)
      if side > 3 or side < -3 then z:K2_SetActorLocation({X = q.X + sin(a) * side, Y = q.Y - cos(a) * side, Z = q.Z}, true, {}, false) q = rec.pos(true) end
      if (d.spray or 0) < bus.now then d.spray = bus.now + .06 puff({X = q.X - cos(a) * 60, Y = q.Y - sin(a) * 60, Z = q.Z - 45}, 4, {20, 44}, {60, 200}) end
      for _, p in ipairs(danger.players()) do
        local l = p:K2_GetActorLocation()
        if not d.hit and (l.X - q.X) ^ 2 + (l.Y - q.Y) ^ 2 < 80 ^ 2 then d.hit = danger.hurt(p, 20, {by = rec, push = 700, from = {X = q.X - cos(a) * 60, Y = q.Y - sin(a) * 60}}) end
      end
      local gone = sqrt((q.X - d.from.X) ^ 2 + (q.Y - d.from.Y) ^ 2)
      if gone > RUN or d.t > 1.1 or d.t > .15 and gone < d.t * 350 then     -- the end of the line, or a wall
        glide(rec, false) hold(rec, 5)
        if d.hit then d.act, d.t = "cheer", 0 creatures.stop(h) else d.act, d.t = "fall", 0 creatures.play(h, "fall") puff(q, 16, {30, 60}, {120, 360}) end
      end
    elseif d.t > (d.act == "fall" and 2.0 or .5) then
      d.act, d.cd = nil, 3.5 + rnd() * 2.5
      hold(rec, nil)
    end
  end,
  on_death = function(rec)
    glide(rec, false) hold(rec, nil)
    if rec.data.lane then rec.data.lane.off() end
  end,
  on_gone = function(rec) if rec.z:IsValid() then glide(rec, false) hold(rec, nil) end end})

---------------------------------------------------------------- the penguins
zombies.define("frost_penguin", {base = "Fast", creature = art("frost_penguin"), maps = {ID}, chance = .22, health = .45, damage = .55, speed = 1, money = .7, hitbox = {36, 88},
  on_spawn = function(rec)
    rec.data.cd = rnd() * .6
    rec.creature.phase = rnd()
    if rec.def.mate then return end
    local p, level = rec.pos(), rec.level                    -- brings the family
    for i = 1, 3 do bus.after(.12 * i, function() if zcore.maps.here() == ID then zombies.spawn("frost_penguin", {X = p.X + cos(i * 2.1) * 115, Y = p.Y + sin(i * 2.1) * 115, Z = p.Z}, {mate = true, level = level}) end end) end
  end,
  on_tick = function(rec, dt)
    local d, h = rec.data, rec.creature
    d.cd = d.cd - dt
    if d.cd > 0 then return end
    d.cd = .15
    local q = rec.pos()
    local _, r = danger.nearest(q)
    local ice = F.on_ice(q.X, q.Y)
    if not d.belly and r and (r > 430 or ice) and r > 170 and not rec.z.Attacking then
      d.belly = true creatures.play(h, "slide") hold(rec, 5) hold(rec, (d.walk or 600) * (ice and 1.9 or 1.45))
    elseif d.belly and (not r or r < (ice and 170 or 330)) then d.belly = false creatures.stop(h) hold(rec, nil)
    elseif d.belly then
      hold(rec, (d.walk or 600) * (ice and 1.9 or 1.45))
      if h.once ~= "slide" then creatures.play(h, "slide") end    -- a hit or a bite ended it
      if rnd() < .5 then puff({X = q.X, Y = q.Y, Z = q.Z - 40}, 3, {14, 30}, {40, 120}) end
    end
  end,
  on_death = function(rec) hold(rec, nil) end, on_gone = function(rec) if rec.z:IsValid() then hold(rec, nil) end end})

---------------------------------------------------------------- the gingerbread man
local LIMBS = {{.75, "arm left", "frost_cookie_arm"}, {.52, "arm right", "frost_cookie_arm"}, {.28, "leg right", "frost_cookie_leg"}}
local function lose(rec, n)
  local d, l = rec.data, LIMBS[n]
  d.lost = n
  local at = creatures.part(rec.creature, l[2]) or rec.pos()
  show(rec, l[2], false)
  local floor = rec.pos().Z - 42
  fx.burst(at, {solid = pack.art("map/" .. l[3]), count = 1, exact = true, size = .93, speed = {260, 420}, up = 1.6, gravity = 1100, life = 4, spin = {-500, 500}, floor = floor, bounce = .35, stay = 2.5})
  fx.burst(at, {solid = pack.art("map/frost_crumb"), count = 6, size = {.4, 1}, speed = {140, 380}, up = 1.4, gravity = 1100, life = 1.2, floor = floor, bounce = .3})
  if n == 3 then creatures.play(rec.creature, "hop") hold(rec, 5) hold(rec, (d.walk or 400) * .8) end
end
zombies.define("frost_ginger", {base = "Basic", creature = art("frost_ginger"), maps = {ID}, chance = .24, health = 1.6, damage = 1, speed = 1.05, money = 1.4,
  on_spawn = function(rec) rec.data.lost, rec.data.hits = 0, 0 end,
  on_hit = function(rec)
    local d = rec.data
    d.hits = d.hits + 1
    local left = rec.hp() and rec.hp() / rec.health or 1 - d.hits * .13
    while d.lost < 3 and left < LIMBS[d.lost + 1][1] and not rec.dead do lose(rec, d.lost + 1) end
    local p = rec.pos()
    fx.burst({X = p.X, Y = p.Y, Z = p.Z + 30}, {solid = pack.art("map/frost_crumb"), count = 3, size = {.3, .7}, speed = {120, 300}, up = 1.2, gravity = 1100, life = .8, floor = p.Z - 42, bounce = .3})
  end,
  on_attack = function(rec) if rec.data.lost >= 2 then creatures.play(rec.creature, "butt") end end,
  on_tick = function(rec) if rec.data.lost == 3 and not rec.creature.once then creatures.play(rec.creature, "hop") end end,
  on_death = function(rec)
    hold(rec, nil)
    local p = rec.pos()
    fx.burst(p, {solid = pack.art("map/frost_crumb"), count = 12, size = {.4, 1.2}, speed = {160, 420}, up = 1.3, gravity = 1100, life = 1.4, floor = p.Z - 42, bounce = .3})
  end,
  on_gone = function(rec) if rec.z:IsValid() then hold(rec, nil) end end})

---------------------------------------------------------------- the skeleton from the lift
zombies.define("frost_boney", {base = "Basic", creature = art("frost_boney"), maps = {ID}, chance = .10, health = .8, damage = .9, speed = 1.15, money = 1.2,
  on_death = function(rec) local p = rec.pos() fx.burst(p, {preset = "bones", count = 5, floor = p.Z - 42, bounce = .4}) end})
