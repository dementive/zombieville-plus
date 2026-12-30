-- What the mutations do. Levels are picked on the screen in mutation.lua; here they are only asked for.
-- Bosses shrug off all of it. Damage is a share of what a zombie of the night's level starts with, so it keeps up with the threat.
local P = ...
local zcore, pack, G, M = P.zcore, P.pack, P.guns, P.mutations
local UEHelpers = require("UEHelpers")
local bus, ui, fx, missions, money = zcore.bus, zcore.ui, zcore.fx, zcore.missions, zcore.money
local random, min, max, cos, sin, pi = math.random, math.min, math.max, math.cos, math.sin, math.pi

local function lv(id) return M.got[id] or 0 end
local function big(z) local r = zcore.zombies.record(z) return (r and r.boss) or z.IsMiniBoss end
local function full(z) return z.MaxHealthCurve:GetFloatValue(max(1, UEHelpers.GetGameModeBase().DifficultyLevel)) end
local function hurt(z, share, style, push)
  if not (z:IsValid() and z.ZombieState == 2) or big(z) then return false end
  local d, have = full(z) * share, z.ZcoreHealth
  if have <= d + .5 then zcore.zombies.kill({z = z}, style or "normal", push) else z.ZcoreHealth = have - d end
  return true
end
local function near(at, radius)
  local out = {}
  for _, z in ipairs(missions.living()) do
    local q = z:K2_GetActorLocation()
    local d = missions.dist(at, q)
    if d < radius then out[#out+1] = {z = z, at = q, d = d} end
  end
  return out
end
local function away(from, to, force, up)
  local dx, dy = to.X - from.X, to.Y - from.Y
  local d = max(1, math.sqrt(dx * dx + dy * dy))
  return {X = dx / d * force, Y = dy / d * force, Z = up}
end
local function feet(p) local l = p:K2_GetActorLocation() return {X = l.X, Y = l.Y, Z = l.Z - p.CapsuleComponent.CapsuleHalfHeight} end
local function bar(p) pcall(function() p:UpdateHealthBar(false) end) end

-- the game's own lawn ornaments, loose in the air
local function prop(name, at, scale)
  local path = fx.meshes[name]
  local mesh = StaticFindObject(path .. "." .. path:match("[^/]+$"))
  if not (mesh and mesh:IsValid()) then return end
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.StaticMeshActor"), at, {Pitch = 0, Yaw = 0, Roll = 0})
  local c = a.StaticMeshComponent
  c:SetMobility(2)
  c:SetStaticMesh(mesh)
  a:SetActorEnableCollision(false)
  a:SetActorScale3D({X = scale, Y = scale, Z = scale})
  return a
end
local function gone(a) if a and a:IsValid() then a:K2_DestroyActor() end end

local R                                        -- everything this mission has put into the world
local function fresh()
  R = {t = 0, birds = {}, bonked = {}, balls = {}, pinged = {}, gnomes = {}, gnome_kills = 0, patches = {}, step = {}, chilled = {}, sneeze = 6,
    tackled = {}, health = {}, bubble = {}}
end
fresh()
local function clear()
  for _, b in pairs(R.birds) do gone(b) end
  for _, g in ipairs(R.gnomes) do gone(g.actor) end
  for _, b in ipairs(R.balls) do b.thing.remove() end
  for _, z in pairs(R.chilled) do if z:IsValid() then z.CustomTimeDilation = 1 end end
  fresh()
end
M.world = function() return R end              -- for tests

local plain = hurt
hurt = function(...) return P.progress.quietly(plain, ...) end      -- not the held gun's kill
P.combat = {hurt = hurt, near = near, big = big, away = away}      -- sandbag.lua uses these too

---------------------------------------------------------------- popcorn
local POP = {.25, .40, .55}
M.pop_chance = POP                             -- for tests
local function pop(at)
  if not M.active() then return end
  fx.burst({X = at.X, Y = at.Y, Z = at.Z + 20}, {shape = {"puff", "puff2"}, colors = {{1, .90, .55}, {1, .97, .82}}, glow = 1.8, count = 30, size = {34, 62},
    speed = {220, 480}, up = 1.8, gravity = 800, life = {.6, 1.0}})
  missions.sound("Grenade/GrenadeBounceMeta", at)
  for _, e in ipairs(near(at, 230)) do hurt(e.z, .6, "normal", away(at, e.at, 250, 350)) end
end

---------------------------------------------------------------- pinball
local function target(from, hit)
  local best
  for _, e in ipairs(near(from, 500)) do
    if not hit[e.z:GetAddress()] and not big(e.z) and (not best or e.d < best.d) then best = e end
  end
  return best and best.z
end
local function roll(at, bounces)
  if #R.balls >= 8 then return end
  local hit = {}
  local z = target(at, hit)
  if not z then return end
  local b = {hit = hit, z = z, left = bounces, pos = {X = at.X, Y = at.Y, Z = at.Z + 20}}
  b.thing = missions.thing{model = pack.art("play_mut_pinball"), at = b.pos, scale = 1.25, spin = 700, no_shadow = true}
  R.balls[#R.balls+1] = b
end
local function balls(dt)
  for i = #R.balls, 1, -1 do
    local b = R.balls[i]
    local z, done = b.z, false
    if not (z:IsValid() and z.ZombieState == 2) then
      b.z = target(b.pos, b.hit)
      done = not b.z
    else
      local q = z:K2_GetActorLocation()
      local dx, dy, dz = q.X - b.pos.X, q.Y - b.pos.Y, q.Z + 20 - b.pos.Z
      local d, step = math.sqrt(dx * dx + dy * dy + dz * dz), 900 * dt      -- slow enough to watch
      if d <= max(60, step) then
        local a = z:GetAddress()
        b.hit[a], R.pinged[a] = true, bus.now + 1.5
        fx.burst({X = q.X, Y = q.Y, Z = q.Z + 30}, {preset = "stars", count = 5, size = {14, 24}})
        missions.sound("BaseballBat/BaseballBat_Hit_Meta", q)
        hurt(z, .5, "normal", away(b.pos, q, 250, 300))
        b.left = b.left - 1
        b.z = b.left > 0 and target(q, b.hit)
        done = not b.z
      else
        b.pos.X, b.pos.Y, b.pos.Z = b.pos.X + dx / d * step, b.pos.Y + dy / d * step, b.pos.Z + dz / d * step
        b.thing.move(b.pos)
        b.spark = (b.spark or 0) - dt
        if b.spark <= 0 then b.spark = .04 fx.burst(b.pos, {preset = "stars", count = 1, size = {10, 18}, speed = {10, 60}, gravity = 0, life = {.2, .3}}) end
      end
    end
    if done then b.thing.remove() table.remove(R.balls, i) end
  end
end

---------------------------------------------------------------- flamingos
local function birds(players)
  local n = lv("flamingo")
  for pi_, p in ipairs(players) do
    local at = feet(p)
    for i = 1, n do
      local key = pi_ * 10 + i
      local a = R.birds[key]
      if not (a and a:IsValid()) then a = prop("Flamingo", at, 1.35) R.birds[key] = a end
      if a then
        local ang = R.t * 3.2 + (i - 1) * 2 * pi / n
        local q = {X = at.X + cos(ang) * 180, Y = at.Y + sin(ang) * 180, Z = at.Z + 8 + math.abs(sin(R.t * 9 + i)) * 22}
        a:K2_SetActorLocationAndRotation(q, {Pitch = 0, Yaw = math.deg(ang) + 90, Roll = 0}, false, {}, true)
        for _, e in ipairs(near(q, 90)) do
          local za = e.z:GetAddress()
          if not big(e.z) and (R.bonked[za] or 0) < bus.now then
            R.bonked[za] = bus.now + .8
            e.z:LaunchCharacter(away(at, e.at, 550, 250), true, true)
            fx.burst({X = e.at.X, Y = e.at.Y, Z = e.at.Z + 40}, {preset = "stars", count = 4, size = {14, 22}})
            missions.sound("BaseballBat/BaseballBat_Hit_Meta", e.at)
            hurt(e.z, .4)
          end
        end
      end
    end
  end
end

---------------------------------------------------------------- gnomes
local EVERY = {10, 8, 6}
local function drop_gnomes()
  for _, p in ipairs(G.players()) do
    if #R.gnomes >= 6 then gone(table.remove(R.gnomes, 1).actor) end
    local at = feet(p)
    local a = prop("LawnGnome", at, 1.5)
    if a then
      R.gnomes[#R.gnomes+1] = {actor = a, at = at, arm = .8, left = 40}
      fx.burst({X = at.X, Y = at.Y, Z = at.Z + 40}, {preset = "dust", count = 6})
    end
  end
end
local function gnomes(dt)
  for i = #R.gnomes, 1, -1 do
    local g = R.gnomes[i]
    g.arm, g.left = g.arm - dt, g.left - dt
    local boom = false
    if g.arm <= 0 then
      for _, e in ipairs(near(g.at, 140)) do if not big(e.z) then boom = true break end end
    end
    if boom then
      fx.play("Explosion", {X = g.at.X, Y = g.at.Y, Z = g.at.Z + 40}, {scale = .6})
      missions.sound("Grenade/GrenadeBounceMeta", g.at)
      zcore.camera.shake(.4, .25)
      for _, e in ipairs(near(g.at, 290)) do hurt(e.z, 1.6, "explode", away(g.at, e.at, 400, 400)) end
    end
    if boom or g.left <= 0 then gone(g.actor) table.remove(R.gnomes, i) end
  end
end

---------------------------------------------------------------- hot feet
local BURNS = {3, 4, 5}
local function flames(at, n)
  fx.burst({X = at.X, Y = at.Y, Z = at.Z + 14}, {shape = "flame", colors = {{.95, .18, .02}, {1, .42, .03}, {1, .66, .05}}, glow = 1.5, count = n, size = {40, 74}, speed = {10, 45},
    up = 1.5, gravity = -90, life = {.45, .8}, radius = 38, spin = {-20, 20}})
end
local function trail(dt, players)
  for _, p in ipairs(players) do
    local a, at = p:GetAddress(), feet(p)
    local last = R.step[a]
    if not last or missions.dist(last, at) > 110 then
      R.step[a] = at
      if last then
        if #R.patches >= 36 then table.remove(R.patches, 1) end
        R.patches[#R.patches+1] = {at = at, left = BURNS[lv("hotfeet")], lick = 0}
        fx.splat(at, {shape = "scorch", size = 120, life = 8})
      end
    end
  end
  for i = #R.patches, 1, -1 do
    local q = R.patches[i]
    q.left, q.lick = q.left - dt, q.lick - dt
    if q.lick <= 0 then q.lick = .35 flames(q.at, 3) end
    if q.left <= 0 then table.remove(R.patches, i) end
  end
  R.burn = (R.burn or 0) - dt
  if R.burn > 0 or #R.patches == 0 then return end
  R.burn = .4
  for _, z in ipairs(missions.living()) do
    local at = z:K2_GetActorLocation()
    for _, q in ipairs(R.patches) do
      if missions.dist(at, q.at) < 100 then hurt(z, .2, "burn") break end
    end
  end
end

---------------------------------------------------------------- cold shoulder
local COLD, PACE = {260, 330, 400}, {.6, .45, .3}
local function chill(dt, players)
  R.cold = (R.cold or 0) - dt
  if R.cold > 0 then return end
  R.cold = .2
  local now = {}
  R.puff = (R.puff or 0) - .2
  for _, p in ipairs(players) do
    local at, r = p:K2_GetActorLocation(), COLD[lv("chill")]
    for _, e in ipairs(near(at, r)) do
      if not big(e.z) then e.z.CustomTimeDilation = PACE[lv("chill")] now[e.z:GetAddress()] = e.z end
    end
    if R.puff <= 0 then
      local f = feet(p)
      for i = 1, 5 do
        local a = random() * 2 * pi
        fx.burst({X = f.X + cos(a) * r * .8, Y = f.Y + sin(a) * r * .8, Z = f.Z + 30}, {preset = "frost", count = 3, size = {16, 28}, speed = {20, 80}, gravity = -30})
      end
    end
  end
  if R.puff <= 0 then R.puff = .8 end
  for a, z in pairs(R.chilled) do if not now[a] and z:IsValid() then z.CustomTimeDilation = 1 end end
  R.chilled = now
end

---------------------------------------------------------------- allergies
local GAP, BLOW = {12, 9, 7}, {320, 390, 460}
local function sneeze(dt, players)
  R.sneeze = R.sneeze - dt
  if R.sneeze > 0 then return end
  local done = false
  for _, p in ipairs(players) do
    local at = p:K2_GetActorLocation()
    local found = near(at, BLOW[lv("sneeze")])
    if #found > 0 then                          -- not wasted on nobody
      done = true
      ui.pop(p, "AHCHOO!", {size = 46, color = ui.WHITE, seconds = 1})
      missions.sound("ZombieSpit/ZombieSpit_Launch_Meta", at)
      zcore.camera.shake(.5, .25)
      local f = feet(p)
      fx.burst({X = f.X, Y = f.Y, Z = f.Z + 8}, {preset = "shock", size = 90, color = {.75, .95, .6}, glow = 2, life = .5, exact = true, rank = 2})
      fx.burst({X = at.X, Y = at.Y, Z = at.Z}, {preset = "bubbles", count = 14, speed = {260, 520}, size = {14, 30}})
      local list = {}
      for _, e in ipairs(found) do
        if not big(e.z) then list[#list+1] = e.z e.z:LaunchCharacter(away(at, e.at, 1000, 250), true, true) end
      end
      if #list > 0 then p:SR_DebuffZombies(list, 1, 1.5, 1.0) end
    end
  end
  if done then R.sneeze = GAP[lv("sneeze")] end
end

---------------------------------------------------------------- linebacker
local REACH, HARD = {140, 165, 190}, {.6, .9, 1.3}
local function tackle(players)
  for _, p in ipairs(players) do
    local v, dust = p:GetVelocity(), p.NS_SprintingDust      -- the game's own sprint dust: out while, and only while, you sprint
    if dust:IsValid() and dust:IsActive() and v.X * v.X + v.Y * v.Y > 200 * 200 then
      local at, n = p:K2_GetActorLocation(), lv("tackle")
      for _, e in ipairs(near(at, REACH[n])) do
        local za = e.z:GetAddress()
        if not big(e.z) and (e.at.X - at.X) * v.X + (e.at.Y - at.Y) * v.Y > 0 and (R.tackled[za] or 0) < bus.now then      -- only what you run into
          R.tackled[za] = bus.now + 1
          e.z:LaunchCharacter(away(at, e.at, 900, 380), true, true)
          fx.burst({X = e.at.X, Y = e.at.Y, Z = e.at.Z + 40}, {preset = "stars", count = 5, size = {16, 26}})
          zcore.camera.shake(.35, .15)
          missions.sound("BaseballBat/BaseballBat_Hit_Meta", e.at)
          hurt(e.z, HARD[n], "normal", away(at, e.at, 700, 500))
        end
      end
    end
  end
end

---------------------------------------------------------------- bubble wrap
local REST = {20, 14, 9}
local function wrap(players)
  for _, p in ipairs(players) do
    local a, now = p:GetAddress(), p.CurrentHealth
    local was = R.health[a]
    if was and now < was - 1 and now > 0 and (R.bubble[a] or 0) <= bus.now then
      R.bubble[a] = bus.now + REST[lv("bubble")]
      p.CurrentHealth = was
      bar(p)
      now = was
      local at = p:K2_GetActorLocation()
      fx.burst({X = at.X, Y = at.Y, Z = at.Z + 20}, {preset = "bubbles", count = 16, colors = {{.6, .85, 1}, {.9, .97, 1}}, speed = {200, 380}, size = {20, 40}})
      ui.pop(p, "POP!", {size = 40, color = ui.BLUE, seconds = .8})
      missions.sound("ProtectiveShield/ProtectiveShield_Meta", at)
    end
    R.health[a] = now
  end
end

---------------------------------------------------------------- on kills
local HEAL, SHARE, TIP = {3, 5, 7}, {.03, .06, .09}, {3, 6, 9}
bus.on("kill", function(k)
  if not M.active() then return end
  local z = k.z
  if not (z and z:IsValid()) then return end
  local a, at = z:GetAddress(), z:K2_GetActorLocation()
  if R.chilled[a] then z.CustomTimeDilation = 1 R.chilled[a] = nil end     -- the body is used again for a new one
  if lv("popcorn") > 0 and random() < POP[lv("popcorn")] then bus.after(.15, function() pop(at) end) end
  if lv("pinball") > 0 and (R.pinged[a] or 0) < bus.now then roll(at, lv("pinball")) end      -- the ball's own kills start no new balls
  if lv("vampire") > 0 then
    for _, p in ipairs(G.players()) do
      if p.CurrentHealth < p.MaxHealth then p.CurrentHealth = min(p.MaxHealth, p.CurrentHealth + HEAL[lv("vampire")]) bar(p) R.health[p:GetAddress()] = p.CurrentHealth end
    end
  end
  if lv("goblin") > 0 then
    for _, p in ipairs(G.players()) do
      local slot = G.held(p)
      local w = G.at(p, slot)
      if w and G.gun(w.MyEnum) and w.CurrentAmmo < w.MaxAmmo then
        w.CurrentAmmo = min(w.MaxAmmo, w.CurrentAmmo + max(1, math.ceil(w.MaxAmmo * SHARE[lv("goblin")])))
        local pc = p.Controller
        local screen = pc:IsValid() and pc.FullScreenCanvas
        if screen and screen:IsValid() then screen:UpdateAmmoCounter(w.MaxAmmo, w.CurrentAmmo, slot) end
      end
    end
  end
  if lv("tips") > 0 then money.add(TIP[lv("tips")]) end
  if lv("gnome") > 0 then
    R.gnome_kills = R.gnome_kills + 1
    if R.gnome_kills >= EVERY[lv("gnome")] then R.gnome_kills = 0 drop_gnomes() end
  end
end)

bus.on("tick", function(dt)
  if dt <= 0 or not next(M.got) or not M.active() then return end
  local s = P.chopper.state()
  if s and (s.phase == "leaving" or s.phase == "gone") then return end
  local players = G.players()
  R.t = R.t + dt
  if lv("bubble") > 0 then wrap(players) end
  if lv("flamingo") > 0 then birds(players) end
  if #R.balls > 0 then balls(dt) end
  if #R.gnomes > 0 then gnomes(dt) end
  if lv("hotfeet") > 0 then trail(dt, players) end
  if lv("chill") > 0 then chill(dt, players) end
  if lv("sneeze") > 0 then sneeze(dt, players) end
  if lv("tackle") > 0 then tackle(players) end
end)
bus.on("mission", clear)
bus.on("mission_end", clear)
bus.on("stop", clear)
bus.on("level", fresh)                          -- forget, do not touch: the level is gone
