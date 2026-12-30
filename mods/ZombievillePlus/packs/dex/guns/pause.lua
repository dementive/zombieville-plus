-- Grandma's Atomic Pause Button: everyone around freezes mid-step. Whatever you do to them is written down and arrives all at once
-- when time starts again.
-- How the waiting works: a frozen zombie's health is set to a number nobody can shoot away, every loss is added up and undone,
-- and at the end it gets its own health back and the whole sum in one blow.
local zcore, pack, D = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local camera, Quick = require("zcore.camera"), require("zcore.quick")
local sqrt, atan, deg, rad, sin, cos, min, max, abs, rnd, pi, floor = math.sqrt, math.atan, math.deg, math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.random, math.pi, math.floor
local SECS, RADIUS = 5, 900
local PLENTY = 1000000                                         -- health while waiting (gear.hp reads anything under five million)
local STILL = .0005                                            -- their clock: all but stopped
local VIOLET, ICE = {.62, .35, 1}, {.7, .93, 1}

local function quad(name, list)                                -- list of {four corners}; the picture's top edge is at the first two
  local m = {name = name, v = {}, n = {}, uv = {}, t = {}}
  for q, c in ipairs(list) do
    local b = (q - 1) * 4
    for i = 1, 4 do m.v[b+i] = {X = c[i][1], Y = c[i][2], Z = c[i][3]} m.n[b+i] = {X = 0, Y = 0, Z = 1} m.uv[b+i] = {X = (i == 1 or i == 4) and 0 or 1, Y = i < 3 and 0 or 1} end
    for _, k in ipairs({0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}) do m.t[#m.t+1] = b + k end
  end
  return m
end
local flat = quad("dex_pause_flat", {{{50, -50, 0}, {50, 50, 0}, {-50, 50, 0}, {-50, -50, 0}}})
local card = fx.quads("dex_pause_card", {{0, 0, 0, 50, 0}})     -- stands upright, to be turned to the camera
local SIGN, DIAL = pack.art("models/dex_pause_sign.png"), pack.art("models/dex_pause_dial.png")

bus.on("level", function() D.paused = nil end)

local function facing()                                        -- yaw and pitch that turn a card to the camera
  local cm = Quick.camera()
  if not cm then return 180, 45 end
  local r = cm:GetCameraRotation()
  return r.Yaw + 180, -r.Pitch
end
local function set_hp(e, v)
  if e.rec and e.rec.set_hp and e.rec.hp_ok then e.rec.set_hp(v) else e.z.ZcoreHealth = v end
end

local function freeze(run, e)
  local z = e.z
  local f = {e = e, dil = z.CustomTimeDilation, bank = 0, hits = 0, t = 0}
  if f.dil <= STILL then f.dil = 1 end
  local hp = gear.hp(e)
  if hp then f.hp = hp set_hp(e, PLENTY) end
  z.CustomTimeDilation = STILL
  run.frozen[#run.frozen+1], run.by[e.a] = f, f
  local at = {X = e.x, Y = e.y, Z = e.h}
  f.sign = run.prop(card, {at = {X = at.X, Y = at.Y, Z = at.Z + 130}, picture = SIGN, shadow = false, scale = .01})
  f.under = D.patch({X = at.X, Y = at.Y, Z = run.floor + 7}, VIOLET, .75)
  run.keep(f.under)
  f.under.s = 1.7
end

local function forget_one(run, i)
  local f = table.remove(run.frozen, i)
  run.by[f.e.a] = nil
  f.sign.remove() f.under.remove()
  if f.pow then f.pow.remove() end
  if f.e.z:IsValid() then f.e.z.CustomTimeDilation = f.dil end
  return f
end

-- time starts again: everything arrives now
local function play(run)
  if run.played then return end
  run.played = true
  local hit, dead, sum = 0, 0, {}
  for i = #run.frozen, 1, -1 do
    local f = run.frozen[i]
    local e = f.e
    local alive = gear.alive(e)
    forget_one(run, i)
    if alive then
      if f.hp then set_hp(e, f.hp) end
      if f.bank > 0 then
        hit = hit + 1
        sum[#sum+1] = {e = e, bank = f.bank, hits = f.hits}
      end
    end
  end
  for _, q in ipairs(sum) do
    local e = q.e
    local at = {X = e.x, Y = e.y, Z = e.h + 20}
    local dx, dy = e.x - run.at.X, e.y - run.at.Y
    local d = max(1, sqrt(dx * dx + dy * dy))
    fx.burst(at, {shape = "pow", color = {1, .8, .2}, glow = 3, count = 1, size = 340, speed = 0, gravity = 0, spin = 0, life = .35, grow = .7})
    fx.burst(at, {shape = "star5", colors = {{1, .85, .2}, {1, 1, .8}, {1, .4, .2}}, glow = 4, count = min(20, 7 + q.hits), clump = 3, size = {34, 60}, speed = {260, 640}, gravity = 900, life = {.5, .9}})
    local killed = gear.hurt(e, q.bank, {push = {X = dx / d * 800, Y = dy / d * 800, Z = 700}})
    if killed then dead = dead + 1 bus.emit("dex_kill", "pause", e)
    else gear.push(e, run.at, 700, {up = 430, spin = (rnd() < .5 and -1 or 1) * 500}) end
  end
  if run.dial then run.dial.remove() run.hand.remove() run.dial = nil end
  local p = {X = run.at.X, Y = run.at.Y, Z = run.floor}
  fx.burst({X = p.X, Y = p.Y, Z = p.Z + 8}, {shape = "ring", ground = true, color = {1, .75, .25}, glow = 2.5, count = 1, size = RADIUS * 2, speed = 0, gravity = 0, spin = 0, life = .45, grow = -.9})
  if hit > 0 then
    fx.flash({X = p.X, Y = p.Y, Z = p.Z + 200}, {color = {1, .8, .4}, power = 3.5, seconds = .35, reach = 1800})
    camera.shake(.9, .35)
    D.sound("Weather/Thunder_Meta", run.at, .8, 1.5)
    D.sound("RocketLauncher/RPG_Explosion_Meta", run.at, .7, .9)
    ui.pop({X = p.X, Y = p.Y, Z = p.Z + 200}, dead > 1 and ("PLAY!  " .. dead .. " AT ONCE") or "PLAY!", {color = {1, .85, .2}, size = 52, seconds = 1.4, up = 60})
  else
    D.sound("DryFire/DryFire_Meta", run.at, 1, .8)
    ui.pop({X = p.X, Y = p.Y, Z = p.Z + 200}, ({"Don't tell grandma.", "Seven letters...", "She didn't notice."})[rnd(3)], {color = ICE, size = 30, seconds = 1.3})
  end
  run.hits, run.kills = hit, dead
end

local function step_one(run, f, i, dt, yaw, pitch)
  local e = f.e
  if not gear.alive(e) then forget_one(run, i) return end
  f.t = f.t + dt
  if f.hp then
    local v = gear.hp(e)
    if v and v < PLENTY - .5 then
      f.bank = f.bank + (PLENTY - v)
      f.hits = f.hits + 1
      set_hp(e, PLENTY)
      f.kick = 1
      local at = {X = e.x, Y = e.y, Z = e.h + 30}
      fx.burst(at, {shape = "star5", color = {1, .85, .25}, glow = 4, count = 4, size = {18, 30}, speed = {120, 260}, gravity = 0, drag = 6, life = {.2, .35}, rank = .8})
      ui.pop({X = e.x, Y = e.y, Z = e.h + 40}, "x" .. f.hits, {color = {1, .8, .2}, size = 22 + min(14, f.hits * 2), seconds = run.left, up = 100, key = "dexpause" .. e.a})
      if not f.pow then
        f.pow = run.prop(card, {at = at, picture = fx.art .. "/pow.png", tint = {1, .55, .08, .95}, shadow = false})
      end
    end
  end
  local pop = min(1, f.t * 8)
  f.sign.x, f.sign.y, f.sign.z = e.x, e.y, e.h + 135
  f.sign.yaw, f.sign.pitch = yaw, pitch
  f.sign.s = .62 * pop * (1 + .5 * max(0, 1 - f.t * 4))
  if f.pow then                                                 -- the pile of pain, bigger with every blow
    f.kick = max(0, (f.kick or 0) - dt * 6)
    local full = min(1, f.bank / gear.unit())
    f.pow.x, f.pow.y, f.pow.z = e.x, e.y, e.h + 45
    f.pow.yaw, f.pow.pitch = yaw, pitch
    f.pow.s = .7 + .9 * full + .5 * f.kick
  end
end

D.gun("pause", {
  name = "Pause Button", title = "Grandma's Atomic Pause Button", price = 50000, ammo = 3, rate = .5, base = "Pistol",
  model = "dex_pause", icon = "dex_pause", color = VIOLET,
  pitch = "Grandma paused the whole world to finish a crossword. I borrowed it. She don't know. She can't, she paused.",
  does = "Every zombie around freezes mid-step. The damage you do arrives all at once when time starts again.",
  facts = {{"Pause", "5 seconds"}, {"Crossword", "Unfinished"}},
  fire = function(run, s)
    if D.paused and not D.paused.done then D.paused.over() end     -- one pause at a time: the old one plays out now
    D.paused = run
    run.frozen, run.by, run.at, run.floor, run.left = {}, {}, {X = s.at.X, Y = s.at.Y, Z = s.at.Z}, s.floor, SECS
    local centre = {X = s.at.X, Y = s.at.Y, Z = s.floor + 5}
    run.dial = run.prop(flat, {at = centre, picture = DIAL, tint = {VIOLET[1] * 1.6, VIOLET[2] * 1.8, VIOLET[3] * 1.8, .62}, shadow = false, scale = .1})
    run.hand = D.light({X = centre.X, Y = centre.Y, Z = centre.Z + 3}, ICE, .9)
    run.keep(run.hand)
    run.hand.sz = .05
    local swept, sweep, tick = 0, 0, 0
    fx.burst({X = centre.X, Y = centre.Y, Z = centre.Z + 6}, {shape = "ring", ground = true, color = ICE, glow = 6, count = 1, size = 150, speed = 0, gravity = 0, spin = 0, life = .45, grow = RADIUS * 2 / 150 - 1})
    fx.flash({X = centre.X, Y = centre.Y, Z = centre.Z + 250}, {color = VIOLET, power = 3, seconds = .5, reach = 1600})
    ui.pop({X = centre.X, Y = centre.Y, Z = centre.Z + 220}, "|| PAUSE", {color = ICE, size = 58, seconds = 1.3, up = 40})
    D.sound("SniperRifle/SniperBoltAction_Meta", s.at, 1, .7)
    D.sound("ProtectiveShield/ProtectiveShield_Meta", s.at, .8, .55)
    run.tick = function(dt)
      run.left = SECS - run.t
      if run.left <= 0 then play(run) run.over() return end
      local grow = min(1, run.t / .22)
      local reach = RADIUS * grow
      sweep = sweep - dt
      if sweep <= 0 then
        sweep = .1
        for _, e in ipairs(gear.near(run.at, reach)) do
          if not e.boss and not e.hold and not e.dex_gone then
            if not run.by[e.a] then freeze(run, e) elseif e.z.CustomTimeDilation > STILL * 2 then e.z.CustomTimeDilation = STILL end
          end
        end
      end
      run.dial.s = RADIUS * 2 / 100 * grow * (1 + .06 * max(0, 1 - abs(run.t - .3) * 8))
      local a = run.t / SECS * 360 - 90                            -- the second hand: once round and time is up
      local h = run.hand
      h.yaw, h.sx, h.sy = a, RADIUS * .93 * grow / 100, .5 + (run.left < 1.2 and .35 * max(0, sin(run.t * 24)) or 0)
      tick = tick - dt
      if tick <= 0 then
        tick = run.left > 1.5 and .5 or .22
        swept = swept + 1
        D.sound("DryFire/DryFire_Meta", run.at, .9, swept % 2 == 0 and 1.7 or 1.25)
      end
      gear.crowd()                                                -- puts e.x and e.y where the zombies are now
      local yaw, pitch = facing()
      for i = #run.frozen, 1, -1 do step_one(run, run.frozen[i], i, dt, yaw, pitch) end
    end
    run.ending = function()
      play(run)
      if D.paused == run then D.paused = nil end
    end
  end,
})
