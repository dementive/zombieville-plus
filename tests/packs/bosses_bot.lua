-- Not a test: a test player for boss fights. Other tests load it with loadfile(ZMOD .. "/tests/packs/bosses_bot.lua", "t", _ENV)().
-- bot.on(f, {dodge = true}): runs around the boss, keeps shooting at it and (with dodge) walks out of what is painted on the ground and
-- out of the way of what flies; helpers that come close are shot first. dodge = false: jogs in a circle and does not look. bot.lost = damage taken so far, bot.hits = how often.
local bot = {lost = 0, hits = 0, by = {}}
local handle
function bot.off() if handle then handle.off() handle = nil end end
function bot.on(f, o)
  bot.off()
  o = o or {}
  local D = zcore.danger
  local mark, mark_at, free_until = nil, 0, 0
  local shot, way, next_look, last, spin, before = 0, nil, 0, nil, 1, {}
  local function risk(x, y, t)              -- how bad is it to stand there in t seconds
    local r = 0
    for _, h in ipairs(D.live) do
      if h.s and h.secs then
        if D.inside(h.s, {X = x, Y = y}, 45) then r = r + 6 + 6 * h.t / h.secs end
      elseif h.parts and h.parts[1] and h.parts[1].x then
        local e, b = h.parts[1], before[h]
        local vx, vy = b and b.vx or 0, b and b.vy or 0
        local d = math.sqrt((e.x + vx * t - x) ^ 2 + (e.y + vy * t - y) ^ 2)
        if d < 190 then r = r + (190 - d) / 25 end
      end
    end
    for _, z in ipairs(f.mates) do if not z.dead and not z.gone then local q = z.pos() local d = math.sqrt((q.X - x) ^ 2 + (q.Y - y) ^ 2) if d < 230 then r = r + (230 - d) / 40 end end end
    local q = f.pos()
    local d = math.sqrt((q.X - x) ^ 2 + (q.Y - y) ^ 2)
    if d < f.radius + 190 then r = r + (f.radius + 190 - d) / 30 end
    return r + math.abs(d - 560) / 400
  end
  handle = bus.on("tick", function(dt)
    local p = player()
    if not p:IsValid() or p.IsDead then return end
    if p.CurrentHealth < (last or p.MaxHealth) - .5 then
      local lost, a = (last or p.MaxHealth) - p.CurrentHealth, f.attack and f.attack.name or f.state
      bot.lost, bot.hits, bot.by[a] = bot.lost + lost, bot.hits + 1, (bot.by[a] or 0) + math.floor(lost)
    end
    if not o.mortal then p.CurrentHealth = p.MaxHealth end
    last = p.CurrentHealth
    for _, h in ipairs(D.live) do
      local e = not h.s and h.parts and h.parts[1]
      if e and e.x then local b = before[h] or {} if b.x and dt > 0 then b.vx, b.vy = (e.x - b.x) / dt, (e.y - b.y) / dt end b.x, b.y = e.x, e.y before[h] = b end
    end
    if bus.now - mark_at > .4 then                                -- pushing against a bench or a car? Everybody would walk around it
      local l = p:K2_GetActorLocation()
      if mark and way and (l.X - mark.X) ^ 2 + (l.Y - mark.Y) ^ 2 < 30 ^ 2 then bot.stuck = (bot.stuck or 0) + 1 way = way + (math.random() < .5 and 1 or -1) * (1.2 + math.random() * 1.6) free_until = bus.now + .45 end
      mark, mark_at = {X = l.X, Y = l.Y}, bus.now
    end
    if bus.now >= next_look and bus.now >= free_until then
      next_look = bus.now + (o.dodge and .12 or .3)                 -- nobody reacts faster than that
      local l, q = p:K2_GetActorLocation(), f.pos()
      local best, low
      if o.dodge then
        for i = -1, 11 do
          local a = i * math.pi / 6
          local far = i < 0 and 0 or 1
          local free = i < 0 and 999 or D.wall(l, math.deg(a), 330)
          local r = 0
          for _, t in ipairs({.2, .45}) do r = r + risk(l.X + math.cos(a) * 600 * t * far, l.Y + math.sin(a) * 600 * t * far, t) end
          if free < 320 then r = r + (320 - free) / 25 end
          if way and i >= 0 then r = r + .4 * (1 - math.cos(a - way)) end
          if not low or r < low then best, low = i < 0 and false or a, r end
        end
        way = best or nil
      else
        local a = math.atan(l.Y - q.Y, l.X - q.X) + spin * 1.5
        if D.wall(l, math.deg(a), 200) < 190 then spin = -spin a = math.atan(l.Y - q.Y, l.X - q.X) + spin * 1.5 end
        way = a
      end
    end
    if way then p:AddMovementInput({X = math.cos(way), Y = math.sin(way), Z = 0}, 1, true) end
    if bus.now - shot > .16 and f.ok() and f.state ~= "dying" and f.state ~= "arrive" then
      shot = bus.now
      local near, l = nil, p:K2_GetActorLocation()              -- like everybody: first the one that is about to bite
      for _, m in ipairs(o.dodge and f.mates or {}) do if not m.dead and not m.gone and m.z.ZombieState == 2 then local q = m.pos() if (q.X - l.X) ^ 2 + (q.Y - l.Y) ^ 2 < 300 ^ 2 then near = m.z end end end
      zc_shoot(1, near or f.z) player().EquippedWeapons[2].CurrentAmmo = 0 end
  end, "bosses_bot")
end
return bot
