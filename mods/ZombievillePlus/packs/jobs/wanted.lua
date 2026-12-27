-- The WANTED: zombies with a name, a hat and a bad habit. All are the game's own bodies, so they walk, bite and drop money as usual.
-- `health` is on top of the 17 times that every boss of the game gets.
local zcore, pack = ...
local M, Z, fx, ui, bus, danger = zcore.missions, zcore.zombies, zcore.fx, zcore.ui, zcore.bus, zcore.danger
local rnd = math.random
local function every(rec, key, secs, dt) local t = (rec.data[key] or secs * rnd()) + dt if t >= secs then rec.data[key] = 0 return true end rec.data[key] = t end
local function ground(rec) local p = rec.pos() return {X = p.X, Y = p.Y, Z = M.ground(p.X, p.Y) or p.Z - 55} end
local function hat(name) return {{pack.art(name), "Head"}} end
local function plain(rec) pcall(function() rec.z.myDMI:SetScalarParameterValue(FName("BossMode"), 0) end) end -- the game paints its bosses purple from head to toe
local function fame(rec) fx.burst(rec.pos(), {preset = "stars", count = 26, up = 2}) for _ = 1, 3 do fx.burst(rec.pos(), {shape = "bill", count = 6, up = 3, speed = {200, 420}, size = {24, 36}}) end end

-- Stinky Pete: a boomer that has not washed since the outbreak. His smell slows you down.
Z.define("jobs_pete", {base = "Boomer", wear = hat("jobs_cowboy"), scale = 1.2, health = 1.6, damage = 1.4, speed = 1.1, money = 15, chance = 0, boss = true, aura = false, on_spawn = plain,
  on_tick = function(rec, dt)
    if every(rec, "puff", .35, dt) then fx.burst(rec.pos(), {shape = {"puff", "puff2"}, soft = true, colors = {{.30, .46, .10}, {.44, .52, .12}}, alpha = .5, count = 2, size = {50, 90}, up = 2, speed = {20, 60}, gravity = -30, life = {.8, 1.4}}) end
    if every(rec, "stink", 2.6, dt) then danger.zone{at = ground(rec), radius = 135, secs = 6, damage = 5, slow = .6, color = {.30, .52, .08}, by = rec, owner = "jobs_wanted"} end
  end, on_death = fame})
-- Tiny Tim: small, quick, and he does not want to talk about it. (Runs away, see the job.)
Z.define("jobs_tim", {base = "Fast", wear = hat("jobs_beanie"), scale = .68, health = 0.8, damage = .4, speed = 1.12, money = 25, chance = 0, boss = true, aura = false, on_spawn = plain,
  on_tick = function(rec, dt) if every(rec, "drop", .8, dt) then fx.burst(rec.pos(), {shape = "bill", count = 1, up = 2, speed = {80, 160}, size = {20, 28}}) end end, on_death = fame})
-- The Twins, Bill and Phil
Z.define("jobs_twin", {base = "Fast", wear = hat("jobs_cowboy"), scale = 1.12, health = 1.0, damage = 1.2, speed = 1.05, money = 8, chance = 0, boss = true, aura = false, on_spawn = plain, on_death = fame})
-- Mayor McBite: still campaigning. Calls voters.
Z.define("jobs_mayor", {base = "Slow", wear = hat("jobs_topper"), scale = 1.12, health = 1.5, damage = 1.4, money = 12, chance = 0, boss = true, aura = false, on_spawn = plain,
  on_tick = function(rec, dt)
    if every(rec, "speech", 9, dt) and rec.age > 3 then
      local p = rec.pos()
      ui.pop({X = p.X, Y = p.Y, Z = p.Z + 90}, ({"Vote for me!", "More brains for everyone!", "I will eat this town!", "No new taxes!"})[rnd(4)], {color = ui.GOLD})
      fx.burst(p, {preset = "shock", lift = -40}) M.horde(3, {at = p, min = 180, max = 420, type = "Basic"})
    end
  end, on_death = fame})
-- The Ghost of Maple Street: when you hurt it, it is suddenly somewhere else.
Z.define("jobs_ghost", {base = "Fast", skin = pack.art("jobs_ghost.png"), scale = 1.15, health = 1.2, damage = 1.3, speed = .95, money = 12, chance = 0, boss = true, aura = false,
  on_spawn = function(rec) plain(rec) pcall(function() rec.z.myDMI:SetScalarParameterValue(FName("BaselineEmissive"), 1.4) end) end,
  on_tick = function(rec, dt) rec.data.rest = (rec.data.rest or 2) - dt if every(rec, "mist", .3, dt) then fx.burst(rec.pos(), {shape = "smoke", soft = true, color = {.55, .85, .95}, alpha = .35, count = 1, size = {60, 100}, up = 1, speed = {10, 40}, gravity = -20, life = {.7, 1.1}}) end end,
  on_hit = function(rec)
    if rec.data.rest and rec.data.rest > 0 or rec.z.ZombieState ~= 2 then return end
    rec.data.rest = 2.4
    local z = rec.z
    local q = M.spot{min = 380, max = 700, clear = 60}
    fx.burst(rec.pos(), {preset = "frost", count = 14}) fx.burst(rec.pos(), {shape = "ghost", color = {.7, .95, 1}, glow = 2, count = 1, size = 70, up = 5, speed = 140, gravity = -60, life = .8})
    z:K2_SetActorLocation({X = q.X, Y = q.Y, Z = q.Z + 62 * 1.15}, false, {}, true)
    bus.after(.05, function() if z:IsValid() and z.ZombieState == 2 then fx.burst(z:K2_GetActorLocation(), {preset = "frost", count = 14}) end end)
  end, on_death = fame})
-- Big Bertha: do not hug.
Z.define("jobs_bertha", {base = "Boomer", scale = 1.65, health = 2.2, damage = 2, speed = .8, money = 18, chance = 0, boss = true, aura = false, on_spawn = plain, hitbox = {72, 150},
  on_tick = function(rec, dt) if every(rec, "step", .7, dt) then fx.burst(ground(rec), {preset = "dust", count = 5, size = {30, 60}}) if M.dist(rec.pos(), M.my_pos()) < 700 then zcore.camera.shake(.25, .15) end end end,
  on_death = function(rec)
    local at = ground(rec)
    fame(rec)
    danger.warn({at = at, radius = 430}, 1.25, {damage = 90, push = 1200, owner = "jobs_wanted", done = function()
      for i = 0, 5 do local a = i * 1.047 fx.play("NS_Explosion", {X = at.X + math.cos(a) * 200, Y = at.Y + math.sin(a) * 200, Z = at.Z + 50}, {scale = 1.2}) end
      M.sound("BoomerExplosion/BoomerDeath", at) zcore.camera.shake(2, .6)
      for _, z in ipairs(M.living()) do if M.dist(z:K2_GetActorLocation(), at) < 450 then Z.kill({z = z}, "explode") end end
    end})
  end})
-- Sir Loin: a chef that ended up on the menu. Only fire finishes him properly (see the job).
Z.define("jobs_loin", {base = "Slow", wear = hat("jobs_chef"), scale = 1.22, health = 1.5, damage = 1.6, money = 14, chance = 0, boss = true, aura = false, on_spawn = plain,
  on_tick = function(rec, dt) if every(rec, "smell", .5, dt) then fx.burst(rec.pos(), {shape = "smoke", soft = true, color = {.5, .45, .4}, alpha = .4, count = 1, up = 3, speed = {40, 80}, gravity = -60, size = {40, 70}, life = {.8, 1.2}, lift = 60}) end end, on_death = fame})
-- Zombina Monroe: the star of Rex' new movie
Z.define("jobs_diva", {base = "Basic", wear = hat("jobs_party"), scale = 1.4, health = 3, damage = 1.2, money = 8, chance = 0, boss = true, aura = false, on_spawn = plain,
  on_tick = function(rec, dt) if every(rec, "glitter", .4, dt) then fx.burst(rec.pos(), {preset = "stars", count = 2, speed = {60, 140}, up = 2, lift = 40}) end end, on_death = fame})
-- Admiral Phlegm guards Captain Peg's treasure
Z.define("jobs_admiral", {base = "Spitter", scale = 1.45, health = 1.8, damage = 1.5, money = 15, chance = 0, boss = true, aura = false, on_spawn = plain, on_death = fame})

-- Not wanted, but special -------------------------------------------------------------------------------------------------
-- party zombies: hit them and candy comes out
local CANDY = {{1, .25, .45}, {1, .75, .15}, {.25, .85, .9}, {.55, 1, .3}, {.7, .35, 1}}
Z.define("jobs_pinata", {base = "Basic", skin = pack.art("jobs_pinata.png"), wear = hat("jobs_party"), scale = 1.05, health = .8, money = 4, chance = 0,
  on_hit = function(rec) fx.burst(rec.pos(), {shape = "confetti", colors = CANDY, glow = 1.3, count = 8, clump = 4, up = 2, speed = {150, 320}, size = {16, 28}}) end,
  on_death = function(rec)
    local p = rec.pos()
    fx.burst(p, {shape = "confetti", colors = CANDY, glow = 1.5, count = 40, clump = 5, up = 3, speed = {240, 620}, size = {18, 34}, life = {.9, 1.6}, gravity = 420})
    fx.burst(p, {shape = "coin", count = 8, up = 3, speed = {200, 420}, size = {18, 26}, floor = p.Z - 55, bounce = .5, stay = 1}) M.sound("CoinPickup/CoinPickup_Meta")
  end})
-- the result of a growth serum
Z.define("jobs_giant", {base = "Basic", scale = 1.8, health = 1.2, damage = 2, speed = .85, money = 8, chance = 0, boss = true,
  aura = false, on_spawn = function(rec) plain(rec) fx.burst(rec.pos(), {preset = "bubbles", count = 20}) end, on_death = fame})

bus.on("mission_end", function() danger.clear("jobs_wanted") Z.types.jobs_pinata.chance = 0 end, "jobs")
bus.on("stop", function() danger.clear("jobs_wanted") end, "jobs")

-- a goal kind for several wanted at once: {kind = "jobs_gang", list = {{zombie=, name=}, ...}, together = 10 (seconds to get them all, or they come back)}
local kind = {stay = true}
local function tag(e, scale)
  local q = e.rec.z:K2_GetActorLocation()
  local x, y = ui.screen({X = q.X, Y = q.Y, Z = q.Z + 95 * scale + 30})
  if not e.tag or not e.tag.ok() then e.tag = ui.text(nil, e.name, {x = x or 0, y = y or 0, size = 24, color = ui.RED, middle = true, z = 10}) end
  e.tag.show(x ~= nil) if x then e.tag.move(x, y) end
end
local function untag(e) if e.tag then e.tag.remove() e.tag = nil end end
function kind.start(job, g)
  local d = job.data
  d.wait, d.all = g.after or 15, {}
  for i, w in ipairs(g.list) do d.all[i] = {zombie = w.zombie, name = w.name, at = i * .7} end
  job:own(function() for _, e in ipairs(d.all) do untag(e) end end)
  job.text = function(j) return not j.data.on and "They are coming..." or j.data.clock and "Quick! The other one: " .. math.ceil(j.data.clock) .. " s" or g.track or "Finish them all" end
end
function kind.tick(job, g, dt)
  local d = job.data
  if not d.on then
    d.wait = d.wait - dt
    if d.wait > 0 then return end
    d.on = true
    ui.banner(g.title or job.def.name, "WANTED", {color = ui.RED, seconds = 3}) M.sound("Weather/Thunder_Meta") zcore.camera.shake(1, .5) job:show()
  end
  local near, best
  for _, e in ipairs(d.all) do
    if not e.dead then
      if e.rec and (e.rec.gone or e.rec.dead) then untag(e) e.rec, e.at = nil, 3 end
      if not e.rec then
        e.at = e.at - dt
        if e.at <= 0 then
          local q = M.spot{min = 500, max = 850, clear = 70}
          e.rec, e.at = Z.spawn(e.zombie, {X = q.X, Y = q.Y, Z = q.Z + 60}), 1
          if e.rec then e.rec.job = job.id end
        end
      elseif e.rec.z.ZombieState == 2 then
        tag(e, e.rec.def.scale or 1)
        local r = M.dist(e.rec.pos(), M.my_pos())
        if not best or r < best then near, best = e.rec, r end
      end
    end
  end
  local id = "job_" .. job.id
  if near then local p = near.pos() M.point(id, {X = p.X, Y = p.Y}) else M.point(id) end
  if d.clock then
    local s = math.ceil(d.clock)
    d.clock = d.clock - dt
    if math.ceil(d.clock) ~= s then job:show() if s <= 4 then M.sound("CountdownBeep/CountdownBeep_Meta") end end
    if d.clock <= 0 then
      d.clock = nil
      for _, e in ipairs(d.all) do if e.dead then e.dead, e.rec, e.at = nil, nil, .2 end end
      job:set(0) job:say("Too slow! He is back", 3)
    end
  end
end
function kind.kill(job, g, k)
  local d = job.data
  for _, e in ipairs(d.all) do
    if e.rec and k.rec == e.rec then
      e.dead = true untag(e)
      if g.together and job.have + 1 < job.want then d.clock = g.together end
      job:add(1)
      return
    end
  end
end
M.kind("jobs_gang", kind)
