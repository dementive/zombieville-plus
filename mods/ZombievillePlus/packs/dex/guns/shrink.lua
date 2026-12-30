-- Family-Size Molecular Cousin Reducer: shrinks what it hits to knee height. Walk into a small one to punt it over the fence.
local zcore, pack, D = ...
local gear, bus, fx, ui, hooks, zombies = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.hooks, zcore.zombies
local danger, camera = require("zcore.danger"), require("zcore.camera")
local sqrt, atan, deg, exp, sin, cos, min, max, abs, rnd = math.sqrt, math.atan, math.deg, math.exp, math.sin, math.cos, math.min, math.max, math.abs, math.random
local GREEN, PINK = {.35, 1, .2}, {1, .2, .65}
local SMALL, REACH, HOW_MANY = .42, 105, 6                     -- how small, how near a boot has to come, zombies a shot
local KEEP = .25                                               -- the health a small one keeps (in ordinary zombies)
local BOSS = 1.5                                               -- a boss is not shrunk, only hurt

local small = {}                                               -- address -> entry, for every zombie that is small now
local ring = fx.quads("dex_shrink_ring", {{0, 0, 0, 50, 0}})
local scl = {X = 1, Y = 1, Z = 1}
local AWW = {"Aww.", "Travel size!", "So small!", "Little guy.", "Fun size!", "Who's a big boy?"}

---------------------------------------------------------------- the body: a corpse stays the size its owner died at
local hooked, changed, dying = {}, {}, nil
local function on_corpse(self)
  local c = self:get()
  local a = c:GetAddress()
  if dying then
    c:SetActorScale3D({X = dying, Y = dying, Z = dying})
    changed[a] = dying
  elseif changed[a] then                                        -- used again for somebody else
    if abs(c:GetActorScale3D().X - changed[a]) < .01 then c:SetActorScale3D({X = 1, Y = 1, Z = 1}) end
    changed[a] = nil
  end
end
local function hook_corpses()
  for _, c in ipairs(FindAllOf("SkelMeshEffect") or {}) do
    local n = c:GetClass():GetFullName():match("%S+$")
    if not hooked[n] and not n:find("Erupt") then hooked[n] = true hooks.on(n .. ":BlueprintSequence", on_corpse) end
  end
end
bus.on("ready", hook_corpses)
bus.on("level", function() small, changed, dying = {}, {}, nil end)
hooks.on("/Script/Exodus.PlayerCharacter:Multicast_KillZombie", function(_, z)
  local g = small[z:get():GetAddress()]
  dying = g and (g.size.X * SMALL) or nil
end, function() dying = nil end)

---------------------------------------------------------------- small and back again
local function resize(g, k, tall)
  local z = g.e.z
  scl.X, scl.Y, scl.Z = g.size.X * k, g.size.Y * k, g.size.Z * k * (tall or 1)
  z:SetActorScale3D(scl)
  g.k = k
end
local function unmark(g) if g.mark then g.mark.remove() g.mark = nil end end
local function restore(g)
  unmark(g)
  small[g.a] = nil
  g.e.dex_small = nil
  local z = g.e.z
  if not z:IsValid() then return end
  gear.free(g.e)
  z:SetActorScale3D(g.size)
  z.CustomTimeDilation = 1
  if z.ZombieState == 2 then z.AttackRange = g.reach end
end

---------------------------------------------------------------- the boot
local function punt(run, g, p)
  local e = g.e
  local l = p:K2_GetActorLocation()
  local x, y = e.x - l.X, e.y - l.Y
  local d = max(sqrt(x * x + y * y), 1)
  x, y = x / d, y / d
  local up, speed, spin = 980, 760, (rnd() < .5 and -1 or 1) * 900
  unmark(g)
  local lift, floor_at = 0, run.floor
  g.flying, g.fx = true, 0
  local ok = gear.hold(e, 4, function(_, h, dt)
    up = up - 1500 * dt
    lift = max(0, lift + up * dt)
    h.lift = lift / (g.size.Z * SMALL)                          -- the body is moved inside a shrunk zombie
    h.roll = h.roll + spin * dt
    h.vx, h.vy = x * speed, y * speed
    g.fx = g.fx - dt
    if g.fx <= 0 then
      g.fx = .04
      fx.burst({X = e.x, Y = e.y, Z = e.h + lift}, {shape = "star5", color = {1, .85, .2}, glow = 4, count = 1, size = {34, 52}, speed = 0, gravity = 0, life = .5, rank = .8})
    end
    if up < 0 and lift <= 1 then g.land = true end
  end)
  if not ok then return end
  local at = {X = e.x, Y = e.y, Z = e.h}
  fx.burst(at, {preset = "stars", count = 14, size = {26, 50}, speed = {300, 620}})
  fx.burst(at, {shape = "pow", color = {1, .9, .3}, glow = 2.5, count = 1, size = 190, speed = 0, gravity = 0, spin = 0, life = .28, grow = .7})
  fx.burst({X = e.x, Y = e.y, Z = floor_at + 6}, {preset = "shock", color = {1, .9, .5}})
  fx.flash(at, {color = {1, .85, .4}, power = 1.6, seconds = .18})
  camera.shake(.45, .18)
  D.sound("BaseballBat/BaseballBat_Hit_Meta", at, 1, 1.15)
  run.punts = run.punts + 1
  ui.pop(at, run.punts > 1 and ("PUNT x" .. run.punts .. "!") or "PUNT!", {color = {1, .85, .15}, size = 38 + min(run.punts, 5) * 5, seconds = 1, key = "dex_punt"})
end
local function landed(run, g)
  local e = g.e
  local at = {X = e.x, Y = e.y, Z = run.floor + 30}
  fx.burst(at, {preset = "dust", count = 8, clump = 2})
  fx.burst(at, {preset = "stars", count = 8})
  D.sound("Zombie/HeadPop3", at, 1, 1.4)
  run.hit(e, 50, {style = "explode"})
end

---------------------------------------------------------------- one that has been hit
local function shrink(run, e)
  local z = e.z
  gear.free(e)
  local s = z:GetActorScale3D()
  local g = {e = e, a = e.a, t = 0, k = 1, size = {X = s.X, Y = s.Y, Z = s.Z}, reach = z.AttackRange}
  small[e.a], e.dex_small = g, true
  z.AttackRange = 0
  run.list[#run.list+1] = g
  local at = {X = e.x, Y = e.y, Z = e.h}
  local foot = {X = e.x, Y = e.y, Z = run.floor + 8}
  fx.burst(foot, {shape = "ring", ground = true, color = GREEN, glow = 5, count = 1, size = 320, speed = 0, gravity = 0, spin = 0, life = .5, grow = -.85})
  fx.burst(foot, {shape = "ring", ground = true, color = PINK, glow = 5, count = 1, size = 250, speed = 0, gravity = 0, spin = 0, life = .7, grow = -.85})
  fx.burst(at, {shape = {"spark", "star5"}, colors = {GREEN, PINK, {1, 1, 1}}, glow = 5, count = 14, clump = 2, size = {14, 30}, speed = {150, 380}, gravity = -200, drag = 3, life = {.4, .8}})
  local v = gear.hp(e)
  local keep = KEEP * gear.unit()
  if v and v > keep then run.hit(e, (v - keep) / gear.unit(), {}) end
end

local function step_small(run, g, dt, players)
  local e = g.e
  local z = e.z
  if not z:IsValid() then small[g.a] = nil return true end
  local state = z.ZombieState
  if state ~= 2 then                                             -- dead: a body of its own kind goes on playing until it is put away
    if state == 3 and e.rec and e.rec.creature then return false end
    restore(g)
    return true
  end
  g.t = g.t + dt
  if g.t < .9 then                                               -- boing
    local wob = exp(-4.5 * g.t)
    local k = SMALL + (1 - SMALL) * wob * cos(17 * g.t)
    resize(g, max(.22, k), 1 + .35 * sin(17 * g.t) * wob)
  elseif not g.done then
    g.done = true
    resize(g, SMALL)
    z.CustomTimeDilation = 1.35                                   -- little legs
    local q = z:K2_GetActorLocation()
    z:K2_SetActorLocation({X = q.X, Y = q.Y, Z = run.floor + z.CapsuleComponent:GetScaledCapsuleHalfHeight() + 4}, false, {}, true)
    g.mark = D.patch({X = q.X, Y = q.Y, Z = run.floor + 7}, PINK, .8)     -- so that one can see whom to kick
    run.keep(g.mark)
  end
  if g.flying then
    if g.land or not e.hold then landed(run, g) g.flying, g.land = false, false end
    return false
  end
  z.AttackRange = 0
  if g.mark then g.mark.x, g.mark.y, g.mark.s = e.x, e.y, 1.15 + .12 * sin(g.t * 9) end
  if g.t > .55 then
    for _, p in ipairs(players) do
      local l = p:K2_GetActorLocation()
      if (e.x - l.X) ^ 2 + (e.y - l.Y) ^ 2 < REACH ^ 2 and abs(e.h - l.Z) < 200 then punt(run, g, p) break end
    end
  end
  return false
end

---------------------------------------------------------------- the shot
local function targets(s)
  local out = {}
  for _, e in ipairs(D.lane(s, 950, 420)) do
    local x, y = e.x - s.at.X, e.y - s.at.Y
    local side = abs(x * s.dir.Y - y * s.dir.X)
    if side < 170 + e.d * .3 and not e.dex_small and not e.dex_gone then
      out[#out+1] = e
      if #out >= HOW_MANY then break end
    end
  end
  return out
end

D.gun("shrink", {
  name = "Cousin Reducer", title = "Family-Size Molecular Cousin Reducer", price = 25000, ammo = 12, rate = 1.5, base = "Revolver",
  model = "dex_shrink", icon = "dex_shrink", color = GREEN,
  pitch = "Same zombie. Less of him. Science calls it a travel size. You can kick it, I won't tell.",
  does = "Shrinks what it hits to knee height. Walk into a small one to punt it.",
  facts = {{"Family size", "6 a shot"}, {"Cousin", "Reduced"}},
  fire = function(run, s)
    if next(hooked) == nil then hook_corpses() end
    run.list, run.punts, run.floor = {}, 0, s.floor
    local wait, rings = targets(s), {}
    local at = {X = s.from.X, Y = s.from.Y, Z = s.floor + 85}
    D.sound("Cryogun/CryogunHit_Meta", s.at, .8, 1.8)
    D.sound("ArcRifle/ArcRiflePowerUp_Meta", s.at, .6, 2)
    fx.flash(at, {color = GREEN, power = 1.4, seconds = .25})
    for i = 1, 7 do                                              -- rings that fly out and get smaller
      local c = i % 2 == 0 and PINK or GREEN
      local p = run.prop(ring, {at = at, yaw = s.yaw, picture = fx.art .. "/ring.png", tint = {c[1] * 3, c[2] * 3, c[3] * 3, 1}, shadow = false, scale = .01})
      rings[i] = {p = p, t = -(i - 1) * .055}
    end
    local boss = {}
    run.tick = function(dt)
      gear.crowd()                                                -- puts e.x and e.y where the zombies are now
      local busy = false
      for _, r in ipairs(rings) do
        r.t = r.t + dt
        local k = r.t / .6
        if k >= 1 then r.p.s = .001
        else
          busy = true
          if k > 0 then
            local d = k * 950
            r.p.x, r.p.y = at.X + s.dir.X * d, at.Y + s.dir.Y * d
            r.p.s = (.9 + 3.4 * min(1, k * 3)) * (1 - .8 * k)        -- big, then travel size
          end
        end
      end
      for i = #wait, 1, -1 do
        local e = wait[i]
        if not gear.alive(e) or e.dex_small or e.dex_gone then table.remove(wait, i)
        elseif run.t * 1500 >= e.d - 80 then
          table.remove(wait, i)
          if e.boss then
            run.hit(e, BOSS, {})
            ui.pop({X = e.x, Y = e.y, Z = e.h + 80}, "Too much cousin.", {color = {1, .55, .8}})
          else
            shrink(run, e)
            if not run.said then run.said = true ui.pop({X = e.x, Y = e.y, Z = e.h + 40}, AWW[rnd(#AWW)], {color = {1, .55, .85}, size = 46, seconds = 1.3}) D.sound("Money/Money_Simple", {X = e.x, Y = e.y, Z = e.h}, .8, 1.9) end
          end
        end
      end
      local players = danger.players()
      for i = #run.list, 1, -1 do
        local g = run.list[i]
        if step_small(run, g, dt, players) then table.remove(run.list, i) end
      end
      if not busy and #wait == 0 and #run.list == 0 and run.t > .8 then run.over() end
    end
    run.ending = function()
      for _, g in ipairs(run.list) do restore(g) end
      run.list = {}
    end
  end,
})
D.shrink_count = function() local n = 0 for _ in pairs(small) do n = n + 1 end return n end
