-- The twelve gadgets and the Moon. Damage is counted in ordinary zombies of the current threat level (1 = kills one).
local zcore, pack, M = ...
local gear, bus, fx, ui, money, danger = zcore.gear, zcore.bus, zcore.fx, zcore.ui, zcore.money, zcore.danger
local min, max, floor, sqrt, sin, cos, atan, rad, deg, rnd, pi = math.min, math.max, math.floor, math.sqrt, math.sin, math.cos, math.atan, math.rad, math.deg, math.random, math.pi
local function up(p, z) return {X = p.X, Y = p.Y, Z = p.Z + z} end
local function turn(a, b, most) local d = (b - a + 540) % 360 - 180 return a + max(-most, min(most, d)) end
local function ease(k) k = max(0, min(1, k)) return k * k * (3 - 2 * k) end
local function pop_in(k) k = min(1, k) local q = k - 1 return 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end        -- grows with a little overshoot
local function yaw_to(ax, ay, bx, by) return deg(atan(by - ay, bx - ax)) end
local DUST = {preset = "dust", count = 10}
local function poof(at, n) fx.burst(up(at, 20), {preset = "dust", count = n or 10}) end
local function ring(at, r, color, secs) fx.burst(up(at, 24), {shape = "shock", ground = true, color = color or {1, .8, .45}, soft = true, alpha = .75, fade = true, count = 1, exact = true, size = r * 2, speed = 0, gravity = 0, life = secs or .45, grow = .15, spin = 0}) end
local function spin_out(run, secs) return run.t > secs - .3 and max(.01, (secs - run.t) / .3) or 1 end   -- shrinks away at the end

---------------------------------------------------------------- 1. leaf blower turret
M.gadget("blower", {name = "Leaf Me Alone 3000", icon = "blower_head", price = 12000, up = {18000, 32000}, cool = {40, 36, 32},
  joke = "HOA approved. The HOA is dead.",
  detail = "A leaf blower on legs. Finds the nearest zombie and blows the whole crowd back down the street.",
  facts = function(l) return {{"Runs for", ({10, 12, 15})[l] .. " s"}, {"Reach", ({6.5, 7.5, 8.5})[l] .. " m"}, {"Extra", l > 2 and "Leaves on fire" or "None"}} end,
  use = function(run, l)
    local at, yaw = M.spot(120)
    local secs, reach, t = ({10, 12, 15})[l], ({650, 750, 850})[l], 0
    local legs = run.prop("blower_base", {at = at, yaw = yaw})
    local head = run.prop("blower_head", {at = up(at, 60), yaw = yaw})
    local s = run.keep(gear.loop("Minigun/MinigunSpinLoop_Meta", at, .7, .8))
    poof(at)
    gear.sound("Interface/Interface_Confirm_Meta", at)
    run.ending = function() poof(at, 6) end
    run.tick = function(dt)
      if run.t > secs then return run.over() end
      local k = pop_in(run.t / .3) * spin_out(run, secs)
      legs.s, head.s = k, k
      head.z = at.Z + 60 * k + sin(run.t * 60) * .8
      local near = gear.near(at, reach)
      if near[1] then yaw = turn(yaw, yaw_to(at.X, at.Y, near[1].x, near[1].y), 260 * dt) else yaw = yaw + 50 * dt end
      head.yaw, head.pitch, head.roll = yaw, 3 + sin(run.t * 47) * 1.5, sin(run.t * 53) * 1.5
      t = t + dt
      if t < .09 or run.t < .3 then return end
      local d = {X = cos(rad(yaw)), Y = sin(rad(yaw)), Z = .05}
      local mouth = {X = at.X + d.X * 95, Y = at.Y + d.Y * 95, Z = at.Z + 78}
      fx.burst(mouth, {preset = "leaves", dir = d, spread = .26, count = 6, clump = 3, exact = true, speed = {reach * 1.5, reach * 2.1}, drag = 1.6, gravity = 40, life = {.4, .65}, size = {22, 34}, colors = l > 2 and {{1, .45, .08}, {1, .7, .2}, {.7, .2, .05}} or nil, glow = l > 2 and 4 or 1})
      fx.burst(mouth, {shape = {"puff", "puff2"}, color = {.72, .74, .70}, soft = true, alpha = .35, dir = d, spread = .2, count = 1, speed = reach * 1.7, drag = 1.6, gravity = -20, life = .5, size = {50, 80}, grow = 1.6, fade = true, rank = .7})
      local lit = {}
      for _, e in ipairs(near) do
        local off = (yaw_to(at.X, at.Y, e.x, e.y) - yaw + 540) % 360 - 180
        if math.abs(off) < 32 or e.d < 90 then
          if not run.hit(e, .42 * t, {from = at, speed = 700, up = 420}) then
            gear.push(e, {X = e.x - at.X + d.X * 200, Y = e.y - at.Y + d.Y * 200}, 780 * (1.15 - e.d / reach * .6), {dir = true, secs = .3})
            if e.hold then e.hold.pitch = 14 + sin(run.t * 30 + e.x) * 6 end
          end
          lit[#lit+1] = e
        end
      end
      if l > 2 and floor(run.t) ~= run.fire and #lit > 0 then run.fire = floor(run.t) gear.debuff(lit, "burn", 1.2, 4) end
      t = 0
    end
  end})

---------------------------------------------------------------- 2. boom box
M.gadget("boombox", {name = "Graveyard Smash", icon = "boombox", price = 15000, up = {22000, 38000}, cool = {48, 44, 40},
  joke = "Nobody knows the words. Or any words.",
  detail = "Nobody resists a good beat. Zombies come over and dance. Then the bass drops. On them.",
  facts = function(l) return {{"Party", ({6, 8, 10})[l] .. " s"}, {"Guest list", ({7.5, 9, 10.5})[l] .. " m around"}, {"Bass drop", ({120, 200, 300})[l] .. "% damage"}} end,
  use = function(run, l)
    local at, yaw = M.spot(150)
    local secs, reach, beat = ({6, 8, 10})[l], ({750, 900, 1050})[l], 0
    local box = run.prop("boombox", {at = at, yaw = yaw + 180})
    local song = run.keep(gear.loop("/Game/Music/ZombievilleHomeBase", at, 1, 1.35))
    local guests, seat = {}, 0
    poof(at)
    run.ending = function() for e in pairs(guests) do gear.free(e) end end
    local function dance(e, h, dt)                          -- walk to a place in the circle, then dance the same steps as everybody
      local tx, ty = at.X + cos(h.seat + run.t * .5) * h.far, at.Y + sin(h.seat + run.t * .5) * h.far
      local dx, dy = tx - e.x, ty - e.y
      local d = sqrt(dx * dx + dy * dy)
      local b = run.t * 2.1 * pi                              -- 126 beats a minute
      if d > 60 then
        local v = min(620, d * 5)
        h.vx, h.vy, h.yaw = dx / d * v, dy / d * v, deg(atan(dy, dx))
        h.lift, h.roll = 0, 8 * sin(b)
      else
        h.vx, h.vy = dx * 4, dy * 4
        local step = floor(run.t * 2.1 / 4) % 3               -- three moves: sway, hop, spin
        if step == 0 then h.yaw, h.roll, h.lift, h.pitch = yaw_to(e.x, e.y, at.X, at.Y), 24 * sin(b), 6 * math.abs(sin(b)), 0
        elseif step == 1 then h.yaw, h.roll, h.lift, h.pitch = yaw_to(e.x, e.y, at.X, at.Y) + 30 * sin(b), 0, 38 * math.abs(sin(b)), 10 * sin(b)
        else h.yaw, h.roll, h.lift, h.pitch = run.t * 380, 10 * sin(b), 10 * math.abs(sin(b)), 0 end
      end
    end
    run.tick = function(dt)
      if run.t > secs then                                    -- the drop
        ring(at, 620, {.7, .35, 1}, .5) ring(at, 420, {1, .5, .9}, .35)
        fx.burst(up(at, 60), {shape = "note", colors = {{.95, .3, .8}, {.35, .8, 1}, {.6, 1, .35}}, glow = 2, count = 26, clump = 2, speed = {500, 1000}, up = 1.4, gravity = 500, life = {.6, 1.1}, size = {30, 54}})
        fx.flash(at, {color = {.8, .35, 1}, power = 2.5, reach = 1100, seconds = .35})
        zcore.camera.shake(1.6, .5)
        gear.sound("RocketLauncher/RPG_Explosion_Meta", at)
        for e in pairs(guests) do gear.free(e) end
        run.blast(at, 520, ({1.2, 2, 3})[l], {speed = 900, fly = 620, up = 620})
        return run.over()
      end
      local b = math.abs(sin(run.t * 2.1 * pi))
      local k = pop_in(run.t / .3) * (1 + (secs - run.t < 1 and .5 * (1 - (secs - run.t)) or 0))
      box.sx, box.sy, box.sz = k * (1 + .10 * (1 - b)), k * (1 + .10 * (1 - b)), k * (1 + .16 * b)
      box.roll, box.z = 5 * sin(run.t * 2.1 * pi), at.Z + 14 * b
      for _, e in ipairs(gear.near(at, reach)) do
        if not guests[e] and not e.boss then
          if gear.hold(e, secs + 1, dance) then
            guests[e] = true
            seat = seat + 1
            local row = floor((seat - 1) / 9)
            e.hold.seat, e.hold.far = (seat * 7 % 9) / 9 * 2 * pi + row * .35, 190 + row * 95
          end
        elseif not e.hold and guests[e] then guests[e] = nil end
      end
      local n = floor(run.t * 2.1)
      if n ~= beat then
        beat = n
        ring(at, 150, n % 2 == 0 and {.9, .3, .8} or {.3, .75, 1}, .4)
        fx.burst(up(at, 110), {shape = "note", colors = {{.95, .3, .8}, {.35, .8, 1}, {.6, 1, .35}, {1, .8, .2}}, glow = 2, count = 3, speed = {120, 240}, up = 3, gravity = -90, life = {.9, 1.3}, size = {30, 46}, spin = {-60, 60}, sway = 120})
        fx.flash(at, {color = ({{1, .3, .8}, {.3, .7, 1}, {.5, 1, .3}, {1, .7, .2}})[n % 4 + 1], power = .8, reach = 700, seconds = .45})
      end
    end
  end})

---------------------------------------------------------------- 3. the freezing gnome
M.gadget("gnome", {name = "Gnome Alone", icon = "gnome", price = 18000, up = {26000, 42000}, cool = {46, 42, 38},
  joke = "He asked for one summer off. One.",
  detail = "A gnome with a grudge and an ice cream cone. He stamps his foot, everybody freezes stiff.",
  facts = function(l) return {{"Works for", ({12, 15, 18})[l] .. " s"}, {"Reach", ({4, 4.8, 5.6})[l] .. " m"}, {"Frozen for", ({1.5, 1.8, 2.1})[l] .. " s"}, {"Extra", l > 1 and "Weak ones shatter" or "None"}} end,
  use = function(run, l)
    local at, yaw = M.spot(130)
    local secs, reach, n = ({12, 15, 18})[l], ({400, 480, 560})[l], 0
    local g = run.prop("gnome", {at = at, yaw = yaw})
    poof(at)
    run.ending = function() fx.burst(up(at, 40), {preset = "frost", count = 12}) end
    run.tick = function()
      if run.t > secs then return run.over() end
      local c = (run.t + 1.5) % 2.1                           -- a stamp every 2.1 seconds: crouch, jump, land
      local near = gear.near(at, reach * 1.4)[1]
      if near then g.yaw = turn(g.yaw, yaw_to(at.X, at.Y, near.x, near.y), 5) end
      local k = .62 * pop_in(run.t / .3) * spin_out(run, secs)
      local squash, hop = 1, 0
      if c > 1.5 and c <= 1.7 then squash = 1 - .3 * sin((c - 1.5) / .2 * pi / 2) elseif c > 1.7 then local q = (c - 1.7) / .4 squash, hop = 1.12, 95 * 4 * q * (1 - q) elseif c < .2 then squash = 1 - .3 * (1 - c / .2) end
      g.sx, g.sy, g.sz, g.z = k * (2 - squash), k * (2 - squash), k * squash, at.Z + hop
      g.roll = c > 1.7 and 0 or 4 * sin(run.t * 9)
      local stamp = floor((run.t + 1.5) / 2.1)
      if stamp ~= n and run.t > .5 then
        n = stamp
        ring(at, reach * 1.05, {.45, .8, 1}, .5)
        fx.burst(up(at, 14), {shape = "flake", colors = {{.6, .88, 1}, {.9, .98, 1}}, glow = 2.5, count = 28, clump = 2, speed = {reach * 1.2, reach * 2}, up = .35, gravity = 120, drag = 2, life = {.5, .9}, size = {24, 40}})
        fx.splat(at, {shape = "scorch", color = {.55, .72, .85}, size = reach * 1.1, life = 2.4, alpha = .5, wet = 1})
        fx.flash(at, {color = {.4, .75, 1}, power = 1.4, reach = 900, seconds = .25})
        gear.sound("Cryogun/CryogunHit_Meta", at)
        zcore.camera.shake(.35, .2)
        local cold = {}
        for _, e in ipairs(gear.near(at, reach)) do
          local v = gear.hp(e)
          if l > 1 and v and not e.boss and v < gear.unit() * .55 then
            run.hit(e, 3, {style = "freeze"}) gear.sound("Cryogun/Shatter_Meta", {X = e.x, Y = e.y, Z = e.h})
          elseif not run.hit(e, ({.25, .32, .4})[l], {style = "freeze"}) then cold[#cold+1] = e end
        end
        gear.debuff(cold, "freeze", ({1.5, 1.8, 2.1})[l], 1)
      end
    end
  end})

---------------------------------------------------------------- 4. cows, and a piano
M.gadget("cow", {name = "Cattle Call", icon = "cow", price = 45000, up = {55000, 90000}, cool = {60, 55, 50},
  joke = "No cows were hurt. They are professionals.",
  detail = "An air strike by very calm cows. They pick the thickest crowd and sit on it.",
  facts = function(l) return {{"Cows", tostring(({3, 5, 7})[l])}, {"Damage each", ({220, 260, 300})[l] .. "%"}, {"Extra", l > 2 and "Ends with a piano" or "None"}} end,
  use = function(run, l)
    local me, yaw = gear.me()
    local n, drops, hit = ({3, 5, 7})[l], {}, {}
    local total = n + (l > 2 and 1 or 0)
    ui.toast(({"Three cows inbound", "Five cows inbound", "Cows and a piano"})[l], "Please look up", {icon = M.icon("cow"), seconds = 2.5})
    gear.sound("Helicopter/Helicopter_Dropoff_Meta", me, .6, 1.3)
    local made = 0
    run.tick = function(dt)
      if made < total and run.t > .25 + made * .34 then
        made = made + 1
        local piano = made > n
        me = gear.me() or me
        local c = M.thickest(me, 1150, 260, hit)
        if not c then local a = rad(yaw) + (rnd() - .5) * 1.8 local d = 280 + rnd() * 450 c = {X = me.X + cos(a) * d, Y = me.Y + sin(a) * d, Z = me.Z} end
        hit[#hit+1] = c
        c.Z = gear.ground(c.X, c.Y, me.Z) or me.Z - 50
        local p = run.prop(piano and "piano" or "cow", {at = up(c, 2600), yaw = rnd(0, 359), scale = piano and 1.5 or 1.15})
        drops[#drops+1] = {p = p, at = c, t = 0, piano = piano, r = piano and 440 or 270, tip = (rnd() - .5) * 50, w = (rnd() - .5) * 160}
        danger.warn({at = up(c, 50), radius = piano and 380 or 230}, .85, {color = {.46, .33, .09}, owner = "market"})
      end
      local busy = made < total
      for _, d in ipairs(drops) do if not d.gone then
        busy = true
        d.t = d.t + dt
        local p = d.p
        local k = d.t / .85
        if k < 1 then
          p.z = d.at.Z + 2600 * (1 - k ^ 1.8)
          p.yaw, p.pitch, p.roll = p.yaw + d.w * dt, d.tip * (1 - k), d.tip * .6 * (1 - k)
        elseif not d.down then
          d.down = d.t
          p.z, p.pitch, p.roll = d.at.Z, 0, 0
          ring(d.at, d.r * 1.3, {1, .85, .55}, .4)
          fx.burst(up(d.at, 20), {preset = "dust", count = 22, clump = 2, size = {60, 120}, speed = {300, 620}})
          fx.burst(up(d.at, 30), {shape = d.piano and "note" or "leaf", colors = d.piano and {{.95, .95, .9}, {.25, .25, .3}} or {{.25, .42, .12}, {.42, .55, .18}}, count = 14, speed = {260, 620}, gravity = 800, life = {.5, 1}, size = {22, 40}})
          fx.splat(d.at, {shape = "cracks", color = {.05, .045, .04}, size = d.r * 1.5, life = 9, wet = 0})
          zcore.camera.shake(d.piano and 2.4 or 1.1, d.piano and .6 or .3)
          gear.sound(d.piano and "RocketLauncher/RPG_Explosion_Meta" or "BoomerExplosion/BoomerDeath", d.at, 1, d.piano and .8 or .6)
          if not d.piano then ui.pop(up(d.at, 120), ({"MOO", "Moo?", "MOOO", "moo."})[rnd(4)], {color = ui.WHITE, size = 34, seconds = 1.1}) end
          run.blast(d.at, d.r, d.piano and 5 or ({2.2, 2.6, 3})[l], {speed = 720, fly = 480, up = 520})
        else                                                    -- squash, jiggle, stand there, then hop away into the sky
          local q = d.t - d.down
          local w = math.exp(-q * 5) * cos(q * 22)
          local s = d.piano and 1.5 or 1.15
          p.sx, p.sy, p.sz = s * (1 + .35 * w), s * (1 + .35 * w), s * (1 - .45 * w)
          local stay = d.piano and 1.6 or 1.1
          if q > stay then
            local g = q - stay
            p.z = d.at.Z + (g < .15 and -10 * sin(g / .15 * pi) or 3600 * (g - .15) ^ 1.7)
            if g > .15 and not d.jump then d.jump = true poof(d.at, 8) end
            p.roll = p.roll + (g > .15 and 260 * dt or 0)
            if g > 1 then d.gone = true p.remove() end
          end
        end
      end end
      if not busy then run.over() end
    end
  end})

---------------------------------------------------------------- 5. the bouncing lawn mower
M.gadget("mower", {name = "The Grim Mower", icon = "mower", price = 35000, up = {42000, 70000}, cool = {44, 40, 36},
  joke = "Cuts grass. Cuts corners. Cuts Gary.",
  detail = "A possessed lawn mower. It smells zombies. Let go of the handle and step back.",
  facts = function(l) return {{"Runs for", ({6, 8, 10})[l] .. " s"}, {"Damage", ({160, 220, 280})[l] .. "%"}, {"Extra", l == 2 and "Hunts faster" or l > 2 and "Two of them" or "None"}} end,
  use = function(run, l)
    local at, yaw, me = M.spot(90, 60)
    local secs, list = ({6, 8, 10})[l], {}
    local s = run.keep(gear.loop("Chainsaw/ChainsawLoop_Meta", at, .9, .75))
    for i = 1, l > 2 and 2 or 1 do
      local m = {p = run.prop("mower", {at = at, yaw = yaw}), x = at.X, y = at.Y, z = at.Z, yaw = yaw + (i == 2 and 35 or 0), look = yaw, cut = {}, free = 0, left = 0, bump = 0, idle = 0}
      list[i] = m
    end
    poof(at)
    run.tick = function(dt)
      if run.t > secs then for _, m in ipairs(list) do fx.burst({X = m.x, Y = m.y, Z = m.z + 40}, {shape = "smoke", soft = true, color = {.12, .12, .12}, alpha = .7, count = 8, speed = {60, 160}, up = 2, gravity = -120, life = {.7, 1.2}, size = {60, 110}, grow = 1, fade = true}) end return run.over() end
      local speed = 930
      for _, m in ipairs(list) do
        m.free = m.free - dt
        if m.free <= 0 then                                   -- look ahead for walls, ten times a second
          m.free = .1
          local d, nx, ny = gear.wall({X = m.x, Y = m.y, Z = m.z + 40}, m.yaw, 200)
          if nx and d < speed * .1 + 75 then
            local vx, vy = cos(rad(m.yaw)), sin(rad(m.yaw))
            local q = 2 * (vx * nx + vy * ny)
            if q < 0 then
              vx, vy = vx - q * nx, vy - q * ny
              m.yaw = deg(atan(vy, vx)) + (rnd() - .5) * 16
              m.bump = .25
              fx.burst({X = m.x, Y = m.y, Z = m.z + 30}, {preset = "sparks", count = 10})
              gear.sound("Grenade/GrenadeBounceMeta", {X = m.x, Y = m.y, Z = m.z}, 1, .7)
              if l > 1 then                                     -- pick somebody on this side of the wall
                for _, e in ipairs(gear.near({X = m.x, Y = m.y}, 1100)) do
                  local a = yaw_to(m.x, m.y, e.x, e.y)
                  if e.d > 200 and cos(rad(a)) * nx + sin(rad(a)) * ny > .15 then m.yaw = a break end
                end
              end
            end
          end
          m.z = gear.ground(m.x, m.y, m.z + 40) or m.z
          m.idle = m.idle + .1
          if m.idle > ({.9, .5, .4})[l] then                    -- nobody met for a while: it smells the next one it can reach
            for k, e in ipairs(gear.near({X = m.x, Y = m.y}, 1500)) do
              if k > 6 then break end
              local a = yaw_to(m.x, m.y, e.x, e.y)
              if e.d > 150 and select(2, gear.wall({X = m.x, Y = m.y, Z = m.z + 40}, a, e.d)) == nil then m.yaw, m.idle = a, 0 break end
            end
          end
          if math.abs(m.x - me.X) + math.abs(m.y - me.Y) > 3200 then m.yaw = yaw_to(m.x, m.y, me.X, me.Y) end
        end
        m.x, m.y = m.x + cos(rad(m.yaw)) * speed * dt, m.y + sin(rad(m.yaw)) * speed * dt
        m.look = turn(m.look, m.yaw, 900 * dt)
        m.bump = max(0, m.bump - dt)
        local p = m.p
        local k = pop_in(run.t / .25) * spin_out(run, secs)
        p.x, p.y, p.z, p.yaw, p.s = m.x, m.y, m.z + math.abs(sin(run.t * 23)) * 5 + sin(m.bump / .25 * pi) * 55, m.look, k
        p.pitch, p.roll = sin(run.t * 31) * 2.5 + sin(m.bump / .25 * pi) * 24, sin(run.t * 27) * 3
        m.left = m.left - dt
        if m.left <= 0 then
          m.left = .05
          fx.burst({X = m.x - cos(rad(m.look)) * 50, Y = m.y - sin(rad(m.look)) * 50, Z = m.z + 20}, {preset = "leaves", count = 3, clump = 3, dir = {X = -cos(rad(m.look)), Y = -sin(rad(m.look)), Z = .7}, spread = .4, colors = {{.22, .46, .10}, {.36, .58, .16}}, speed = {250, 480}, gravity = 600, life = {.4, .7}, rank = .8})
          for _, e in ipairs(gear.near({X = m.x, Y = m.y}, 105)) do
            if (m.cut[e] or -1) < run.t then
              m.cut[e], m.idle = run.t + .5, 0
              gear.sound("Chainsaw/ChainsawHits_Meta", {X = e.x, Y = e.y, Z = e.h})
              fx.burst({X = e.x, Y = e.y, Z = e.h + 10}, {preset = "gore", count = 12})
              run.hit(e, ({1.6, 2.2, 2.8})[l], {style = "axe", from = {X = m.x - cos(rad(m.yaw)) * 120, Y = m.y - sin(rad(m.yaw)) * 120}, speed = 640, fly = 380, up = 480})
            end
          end
        end
      end
    end
  end})

---------------------------------------------------------------- 6. riding a can of beans
M.gadget("beans", {name = "The Bean Machine", icon = "beans", price = 25000, up = {30000, 50000}, cool = {18, 15, 12},
  joke = "Silent. Deadly. Mostly the second one.",
  detail = "Ride a can of beans over everybody's heads. Do not be near the landing. Or behind it.",
  facts = function(l) return {{"Jump", ({8, 10, 12})[l] .. " m"}, {"Landing", ({150, 200, 260})[l] .. "%"}, {"Extra", l > 2 and "A cloud stays behind" or "None"}} end,
  use = function(run, l)
    local at, yaw, p = gear.me()
    local v = p:GetVelocity()
    if v.X * v.X + v.Y * v.Y > 2500 then yaw = deg(atan(v.Y, v.X)) end
    local far, to = ({800, 1000, 1200})[l], nil
    for _, side in ipairs({0, 12, -12, 25, -25, 40, -40, 60, -60}) do  -- the farthest free landing place in that direction
      for d = far, far * .4, -100 do
        local x, y = at.X + cos(rad(yaw + side)) * d, at.Y + sin(rad(yaw + side)) * d
        local z = zcore.missions.inside(x, y, 60) and zcore.maps.walkable(x, y) and zcore.missions.ground(x, y, 60)
        if z then to = {X = x, Y = y, Z = z + (at.Z - (gear.ground(at.X, at.Y, at.Z) or at.Z - 50))} break end
      end
      if to then break end
    end
    if not to then return false end
    run.to = to
    local m, secs = p.CharacterMovement, .95 + far / 4000
    local can = run.prop("beans", {at = at, yaw = yaw, scale = .01})
    local puff = 0
    m:SetMovementMode(5, 0)
    danger.grace(secs + .5)
    fx.burst(up(at, -30), {shape = {"puff", "cloud"}, soft = true, color = {.42, .62, .16}, alpha = .75, count = 12, clump = 2, speed = {200, 420}, up = .4, life = {.7, 1.2}, size = {80, 150}, grow = .8, fade = true, gravity = -40})
    gear.sound("RocketLauncher/RPG_Explosion_Meta", at, .7, 1.7)
    run.blast(at, 200, .4, {speed = 700})
    run.ending = function() if p:IsValid() and m.MovementMode == 5 then m:SetMovementMode(3, 0) end end
    run.tick = function(dt)
      if not p:IsValid() or p.IsDead then return run.over() end
      local k = min(1, run.t / secs)
      local h = 430 * 4 * k * (1 - k)
      local x, y, z = at.X + (to.X - at.X) * k, at.Y + (to.Y - at.Y) * k, at.Z + (to.Z - at.Z) * k + h
      local s = .8 * pop_in(run.t / .15)
      run.safe()
      p:K2_SetActorLocation({X = x, Y = y, Z = z}, false, {}, true)
      m.Velocity = {X = 0, Y = 0, Z = 0}
      can.x, can.y, can.z, can.yaw, can.s = x, y, z - 50 - 95 * s, yaw + run.t * 200, s
      can.roll = 8 * sin(run.t * 16)
      puff = puff - dt
      if puff <= 0 then
        puff = .035
        fx.burst({X = x, Y = y, Z = z - 140}, {shape = {"puff", "puff2"}, soft = true, color = {.45, .66, .18}, alpha = .7, count = 1, speed = {30, 90}, up = 0, gravity = 120, life = {.6, .9}, size = {60, 110}, grow = 1.2, fade = true})
        fx.burst({X = x, Y = y, Z = z - 130}, {preset = "sparks", dir = {X = 0, Y = 0, Z = -1}, count = 2, speed = {300, 500}})
      end
      if k >= 1 then
        m:SetMovementMode(3, 0)
        local r = ({320, 380, 440})[l]
        local floor_ = {X = to.X, Y = to.Y, Z = to.Z - 50}
        ring(floor_, r * 1.2, {.7, 1, .3}, .45)
        fx.burst(up(floor_, 20), {shape = {"puff", "cloud"}, soft = true, color = {.42, .62, .16}, alpha = .75, count = 16, clump = 2, speed = {350, 700}, up = .25, life = {.6, 1.1}, size = {90, 160}, grow = .8, fade = true})
        fx.burst(up(floor_, 40), {shape = "drop", color = {.45, .20, .06}, count = 16, speed = {300, 650}, gravity = 1200, life = {.5, .9}, size = {16, 28}, up = 1.5})
        fx.splat(floor_, {shape = "splat2", color = {.30, .13, .04}, size = r * .9, life = 8, wet = .7})
        zcore.camera.shake(1.3, .35)
        gear.sound("BoomerExplosion/BoomerDeath", floor_, 1, 1)
        run.blast(floor_, r, ({1.5, 2, 2.6})[l], {speed = 850, fly = 520, up = 560})
        can.remove()
        if l > 2 then                                         -- the cloud: slows and stings for four seconds
          local t0, tick = run.t, 0
          run.ending = nil
          run.tick = function(d)
            if run.t - t0 > 4 then return run.over() end
            tick = tick - d
            if tick <= 0 then
              tick = .25
              fx.burst(up(floor_, 40), {shape = {"puff", "cloud"}, soft = true, color = {.40, .58, .15}, alpha = .5, count = 2, radius = 180, speed = {20, 60}, gravity = -20, life = {.9, 1.4}, size = {110, 180}, fade = true, rank = .7})
              for _, e in ipairs(gear.near(floor_, 280)) do run.hit(e, .12) end
            end
          end
        else run.over() end
      end
    end
  end})

---------------------------------------------------------------- 7. tornado in a jar
M.gadget("jar", {name = "Tornado in a Jar", icon = "jar", price = 55000, up = {60000, 95000}, cool = {58, 54, 50},
  joke = "Best before: outside.",
  detail = "Throw it and run. The storm picks everybody up, spins them until they are sick and lets go.",
  facts = function(l) return {{"Blows for", ({8, 10, 12})[l] .. " s"}, {"Pull", ({5, 6, 7})[l] .. " m"}, {"Spin damage", ({35, 45, 60})[l] .. "% a second"}, {"Throw", ({120, 160, 200})[l] .. "%"}} end,
  use = function(run, l)
    local to, yaw, me = M.spot(560)
    local secs, reach = ({8, 10, 12})[l], ({500, 600, 700})[l]
    local jar = run.prop("jar", {at = me, yaw = yaw, scale = .6})
    local rings, at, inside, dust, look = {}, {X = to.X, Y = to.Y, Z = to.Z}, {}, 0, 0
    gear.sound("Grenade/GrenadeThrow_Meta", me)
    local goal
    run.ending = function() for e in pairs(inside) do gear.free(e) end end
    local function whirl(e, h, dt)
      h.w = min(9, h.w + 7 * dt)
      h.a = h.a + h.w * dt
      h.r = h.r + (h.r0 - h.r) * min(1, 2.2 * dt)
      h.lift = h.lift + (h.top + 30 * sin(run.t * 4 + h.a) - h.lift) * min(1, 1.6 * dt)
      local tx, ty = at.X + cos(h.a) * h.r, at.Y + sin(h.a) * h.r
      if (tx - e.x) ^ 2 + (ty - e.y) ^ 2 > 260 ^ 2 then       -- a wall got in the way: it drops out
        h.late = (h.late or 0) + dt
        if h.late > .5 then inside[e] = nil h.till = 0 return end
      else h.late = nil end
      h.vx, h.vy = (tx - e.x) * 9, (ty - e.y) * 9
      h.yaw, h.roll, h.pitch = deg(h.a) * 1.5, 40 + 30 * sin(h.a * .7), 50 * sin(h.a * .5)
    end
    run.tick = function(dt)
      if run.t < .55 then                                     -- the throw
        local k = run.t / .55
        jar.x, jar.y, jar.z, jar.roll = me.X + (to.X - me.X) * k, me.Y + (to.Y - me.Y) * k, me.Z + (to.Z - me.Z) * k + 700 * k * (1 - k), run.t * 900
        return
      end
      if #rings == 0 then
        jar.remove()
        fx.burst(up(at, 20), {shape = "shard", colors = {{.35, .55, .55}, {.6, .8, .8}}, count = 14, speed = {250, 520}, gravity = 1000, life = {.4, .8}, size = {16, 30}})
        gear.sound("Cryogun/Shatter_Meta", at) gear.sound("Weather/Thunder_Meta", at)
        for i = 1, 9 do rings[i] = run.prop("twister", {at = at, scale = .01}) end
        run.t0 = run.t
        run.keep(gear.loop("Minigun/MinigunSpinLoop_Meta", at, .8, .5))
      end
      local t = run.t - run.t0
      if t > secs then                                        -- let go of everybody
        for e in pairs(inside) do
          local h = e.hold
          if h and gear.alive(e) then
            local far = h.lift
            gear.free(e)
            if not run.hit(e, ({1.2, 1.6, 2})[l], {from = at, speed = 1000, fly = 420, up = 700}) and e.hold then e.hold.lift = far end
          end
        end
        inside = {}
        ring(at, 500, {.8, .85, .8}, .5) poof(at, 16)
        gear.sound("Weather/Thunder_Meta", at)
        zcore.camera.shake(1, .4)
        return run.over()
      end
      look = look - dt
      if look <= 0 then look = .8 goal = M.thickest(at, 1500, 300) end
      if goal then
        local dx, dy = goal.X - at.X, goal.Y - at.Y
        local d = max(1, sqrt(dx * dx + dy * dy))
        local v = min(260, d * 2)
        local a = rad(deg(atan(dy, dx)) + 35 * sin(run.t * 1.7))
        local x, y = at.X + cos(a) * v * dt, at.Y + sin(a) * v * dt
        local z = gear.ground(x, y, at.Z + 40)
        if z and z < at.Z + 60 then at.X, at.Y, at.Z = x, y, at.Z + (z - at.Z) * min(1, dt * 6) end
      end
      local k = ease(t / .6) * (secs - t < .4 and (secs - t) / .4 or 1)
      for i, p in ipairs(rings) do
        local f = (i - .5) / 9
        local wob = 46 * f
        p.x, p.y, p.z = at.X + cos(run.t * 3.1 - i * .55) * wob, at.Y + sin(run.t * 3.1 - i * .55) * wob, at.Z + 14 + 560 * f ^ 1.12 * k
        p.yaw, p.pitch, p.roll = -run.t * (900 - 480 * f) + i * 50, 7 * sin(run.t * 5 + i), 7 * cos(run.t * 5 + i)
        local s = (.30 + 1.55 * f ^ 1.35) * k
        p.sx, p.sy, p.sz = s, s, s * .9 + .5 * k
      end
      dust = dust - dt
      if dust <= 0 then
        dust = .07
        fx.burst(up(at, 20), {shape = {"puff", "puff2"}, color = {.40, .38, .32}, soft = true, alpha = .55, count = 2, radius = 90, speed = {160, 320}, up = .5, gravity = -120, life = {.5, .9}, size = {60, 120}, grow = .8, fade = true, rank = .8})
        fx.burst(up(at, 150 + rnd() * 250), {shape = {"leaf", "paper"}, colors = {{.36, .42, .14}, {.7, .66, .52}, {.45, .28, .1}}, count = 1, radius = 150, speed = {200, 400}, up = .4, gravity = 60, life = {.5, .9}, size = {20, 34}, spin = {-500, 500}, rank = .7})
      end
      local caught = 0
      for _, e in ipairs(gear.near(at, reach)) do
        if inside[e] and not e.hold then inside[e] = nil end
        if e.boss then if t % .5 < dt then run.hit(e, .3, {from = at, speed = 300}) end
        elseif inside[e] then
          caught = caught + 1
          if run.hit(e, ({.35, .45, .6})[l] * dt) then inside[e] = nil end
        elseif caught < 22 then
          if e.d < 170 then
            if gear.hold(e, secs - t + .5, whirl) then
              inside[e] = true
              local h = e.hold
              h.a, h.r, h.r0, h.w, h.top = atan(e.y - at.Y, e.x - at.X), e.d, 70 + rnd() * 110, 2, 90 + rnd() * 330
            end
          else gear.push(e, {X = at.X - e.x + (at.Y - e.y) * .5, Y = at.Y - e.y - (at.X - e.x) * .5}, 520 * (1.3 - e.d / reach), {dir = true, secs = .25}) end
        end
      end
    end
  end})

---------------------------------------------------------------- 8. mirror ball
local BEAMS = {{1, .15, .45}, {.15, .75, 1}, {.45, 1, .2}, {1, .7, .1}, {.75, .3, 1}, {1, .35, .1}, {.2, 1, .75}, {1, .3, .85}}
M.gadget("disco", {name = "Disco Inferno", icon = "disco", price = 40000, up = {48000, 80000}, cool = {52, 48, 44},
  joke = "Stayin' alive. You, not them.",
  detail = "A mirror ball rises, and every light is a laser. Zombies are too dazzled to run.",
  facts = function(l) return {{"Shines for", ({8, 10, 12})[l] .. " s"}, {"Lasers", tostring(({4, 6, 8})[l])}, {"Each hit", ({90, 110, 140})[l] .. "%"}, {"Reach", "6 m"}} end,
  use = function(run, l)
    local at, yaw = M.spot(170)
    local secs, n, reach = ({8, 10, 12})[l], ({4, 6, 8})[l], 620
    local ball = run.prop("disco", {at = up(at, 40), yaw = yaw, scale = .01})
    local beams, spots, cut, flash, sparkle = {}, {}, {}, 0, 0
    for i = 1, n do beams[i] = run.prop("beam", {at = at, glow = BEAMS[i], power = 3, scale = .01}) spots[i] = run.keep(M.patch(at, BEAMS[i], .8)) spots[i].s = .01 end
    run.keep(gear.loop("ArcRifle/ArcRiflePowerUp_Meta", at, .6, 1))
    gear.sound("EnergyRifle/EnergyRifle_Ready", at)
    run.ending = function() fx.burst(up(at, 250), {shape = "shard", colors = {{.8, .9, 1}, {.5, .6, .9}, {.9, .6, .9}}, glow = 2, count = 22, speed = {300, 600}, gravity = 900, life = {.5, .9}, size = {16, 32}}) gear.sound("Cryogun/Shatter_Meta", at) end
    run.tick = function(dt)
      if run.t > secs then return run.over() end
      local rise = ease(run.t / .7)
      local h = 40 + 215 * rise
      ball.z, ball.yaw, ball.s = at.Z + h, ball.yaw + 150 * dt, .85 * pop_in(run.t / .4)
      local on = run.t > .7
      local w = run.t * 74                                      -- degrees; the odd ones turn the other way at level 2 and 3
      for i, b in ipairs(beams) do
        local a = i * 360 / n + (i % 2 == 0 and l > 1 and -w * .8 or w)
        local far = reach * (.72 + .28 * sin(run.t * 2.3 + i * 1.7))
        local L = sqrt(far * far + h * h)
        b.x, b.y, b.z, b.yaw, b.pitch = at.X, at.Y, at.Z + h, a, -deg(atan(h - 30, far))
        b.sx, b.sy, b.sz = on and L / 100 * ease((run.t - .7) / .25) or .01, on and 1.5 + .5 * sin(run.t * 40 + i) or .01, on and 1.5 or .01
        b.a, b.far = a, far
        local q = spots[i]
        q.x, q.y, q.z, q.yaw, q.sx, q.sy = at.X + cos(rad(a)) * far, at.Y + sin(rad(a)) * far, at.Z + 14 + i * .3, a, on and 2.6 or .01, on and 1.9 or .01
      end
      if not on then return end
      flash = flash - dt
      if flash <= 0 then
        flash = .3
        run.c = (run.c or 0) + 1
        fx.flash(at, {color = BEAMS[run.c % 8 + 1], power = 1.5, reach = 900, seconds = .4, up = 200})
        for i = 1, n do local b = beams[i] fx.burst({X = at.X + cos(rad(b.a)) * b.far, Y = at.Y + sin(rad(b.a)) * b.far, Z = at.Z + 14}, {preset = "sparks", color = BEAMS[i], count = 2, colors = false, rank = .7}) end
      end
      for _, e in ipairs(gear.near(at, reach + 60)) do
        local a = yaw_to(at.X, at.Y, e.x, e.y)
        for i, b in ipairs(beams) do
          local off = math.abs((a - b.a + 540) % 360 - 180)
          if e.d < b.far + 30 and e.d * sin(rad(min(90, off))) < 55 and off < 90 and (cut[e] or -1) < run.t then
            cut[e] = run.t + .45
            fx.burst({X = e.x, Y = e.y, Z = e.h}, {shape = "spark", color = BEAMS[i], add = true, glow = 6, count = 8, speed = {200, 480}, life = {.25, .5}, size = {20, 44}})
            gear.sound("EnergyRifle/EnergyBulletHits", {X = e.x, Y = e.y, Z = e.h})
            run.hit(e, ({.9, 1.1, 1.4})[l], {style = rnd() < .5 and "energy" or "burn", from = at, speed = 160})
            break
          end
        end
        if not e.hold and not e.boss and gear.alive(e) then            -- dazzled: slow and swaying
          gear.hold(e, .3, function(q, hh) local d = yaw_to(q.x, q.y, at.X, at.Y) hh.yaw = d + 40 * sin(run.t * 5 + q.a % 7) hh.vx, hh.vy, hh.roll = cos(rad(d)) * 110, sin(rad(d)) * 110, 16 * sin(run.t * 9 + q.a % 5) end)
        end
      end
    end
  end})

---------------------------------------------------------------- 9. the cash magnet
M.gadget("magnet", {name = "Cash Magnet", icon = "magnet", price = 20000, up = {28000, 46000}, cool = {50, 46, 42},
  joke = "Attracts coins, belt buckles and lawsuits.",
  detail = "All the money on the street flies to you. Zombies too, until their pockets are empty.",
  facts = function(l) return {{"Works for", ({8, 10, 12})[l] .. " s"}, {"Reach", ({7, 8.5, 10})[l] .. " m"}, {"Per pocket", "$" .. ({15, 25, 40})[l] .. " and up"}, {"Switch", ({80, 110, 150})[l] .. "% damage"}} end,
  use = function(run, l)
    local secs, reach = ({8, 10, 12})[l], ({700, 850, 1000})[l]
    local me = gear.me()
    local m = run.prop("magnet", {at = up(me, 90), scale = .01})
    local robbed, coins, look, take, pulse, mine = {}, {}, 0, 0, 0, {}
    run.earned = 0
    run.keep(gear.loop("ArcRifle/ArcRiflePowerUp_Meta", me, .7, .7))
    local function pay(n) take = take + n run.earned = run.earned + n end
    run.ending = function() if take >= 1 then money.add(floor(take)) take = 0 end end
    run.tick = function(dt)
      local at, yaw = gear.me()
      if not at then return run.over() end
      local k = pop_in(run.t / .3) * spin_out(run, secs)
      m.x, m.y, m.z, m.s = at.X, at.Y, at.Z + 136 + 7 * sin(run.t * 5), .58 * k
      m.yaw, m.roll, m.pitch = run.t * 210, 0, 90
      look, pulse = look - dt, pulse - dt
      if pulse <= 0 then
        pulse = .5
        fx.burst({X = at.X, Y = at.Y, Z = at.Z - 26}, {shape = "ripple", ground = true, soft = true, alpha = .8, color = {1, .22, .16}, count = 1, exact = true, size = reach * 1.6, speed = 0, gravity = 0, life = .5, grow = -.85, spin = 0})
      end
      if look <= 0 then
        look = .5
        coins = {}
        for _, c in ipairs(FindAllOf("BP_MoneyPickup_C") or {}) do if c:IsValid() and c.IsLive then coins[#coins+1] = c end end
      end
      for _, c in ipairs(coins) do if c:IsValid() and c.IsLive then
        local q = c:K2_GetActorLocation()
        local dx, dy = at.X - q.X, at.Y - q.Y
        local d = sqrt(dx * dx + dy * dy)
        local v = min(d, (900 + 60000 / max(d, 60)) * dt)
        if d > 5 then c:K2_SetActorLocation({X = q.X + dx / d * v, Y = q.Y + dy / d * v, Z = q.Z}, false, {}, false) end
      end end
      for _, e in ipairs(gear.near(at, reach)) do
        if not robbed[e] then
          if e.d > 190 and not e.boss then
            gear.push(e, at, -640, {secs = .25})
            if e.hold then e.hold.pitch, e.hold.yaw = 28, yaw_to(e.x, e.y, at.X, at.Y) + 180 end   -- dragged along by the belt buckle
          else
            robbed[e] = true
            local n = ({15, 25, 40})[l] + rnd(0, 6) + 2 * M.threat()
            pay(n)
            ui.pop({X = e.x, Y = e.y, Z = e.h}, "+$" .. n, {color = ui.GREEN})
            fx.burst({X = e.x, Y = e.y, Z = e.h + 10}, {shape = {"coin", "bill"}, colors = {{1, .78, .2}, {.45, .75, .3}}, glow = 1.4, count = 7, speed = {180, 380}, up = 1.6, gravity = 900, life = {.5, .8}, size = {20, 32}})
            gear.sound("Money/Money_Small_Meta", at)
            run.hit(e, ({.3, .4, .5})[l], {from = at, speed = 520, fly = 200})
          end
        elseif e.d < 250 and not e.hold then gear.push(e, at, 460, {secs = .3})    -- empty pockets are not attractive any more
        end
      end
      if take >= 40 or run.t > secs - .1 then local n = floor(take) take = take - n if n > 0 then money.add(n) end end
      if run.t > secs then                                    -- the poles change
        ring({X = at.X, Y = at.Y, Z = at.Z - 50}, 520, {.3, .5, 1}, .45)
        fx.flash(at, {color = {.4, .55, 1}, power = 2, reach = 900, seconds = .3})
        zcore.camera.shake(.9, .3)
        gear.sound("ProtectiveShield/ProtectiveShield_Meta", at)
        run.blast(at, 520, ({.8, 1.1, 1.5})[l], {speed = 1050, fly = 380, up = 480})
        if run.earned > 0 then ui.pop(up(at, 60), "+$" .. floor(run.earned), {color = ui.GOLD, size = 40, seconds = 1.2}) end
        return run.over()
      end
    end
  end})

---------------------------------------------------------------- 10. bubble gum shield
local half                                                       -- the front half of a ball, with one picture laid over it
local function dome()
  if half then return half end
  half = {name = "market_dome", v = {}, n = {}, uv = {}, t = {}}
  local N, R = 28, 8
  for r = 0, R do
    local a = r / R * pi / 2
    for i = 0, N - 1 do
      local b = i / N * 2 * pi
      local x, y, z = cos(a), sin(a) * cos(b), sin(a) * sin(b)
      half.v[#half.v+1] = {X = x * 100, Y = y * 100, Z = z * 100}
      half.n[#half.n+1] = {X = x, Y = y, Z = z}
      half.uv[#half.uv+1] = {X = .5 + y * .49, Y = .5 - z * .49}
    end
  end
  for r = 0, R - 1 do for i = 0, N - 1 do
    local a, b, c, d = r * N + i, r * N + (i + 1) % N, (r + 1) * N + i, (r + 1) * N + (i + 1) % N
    for _, k in ipairs({a, c, b, b, c, d, a, b, c, b, d, c}) do half.t[#half.t+1] = k end
  end end
  return half
end
M.gadget("gum", {name = "Bubble Trouble", icon = "bubblegum", price = 30000, up = {36000, 60000}, cool = {46, 42, 38},
  joke = "Chewed. Slightly. By a professional.",
  detail = "A bubble so big you can live in it. Bites do not count in there. When it pops, it pops hard.",
  facts = function(l) return {{"Holds", ({5, 6.5, 8})[l] .. " s"}, {"Bounce", ({25, 35, 50})[l] .. "%"}, {"Pop", ({110, 160, 240})[l] .. "%"}} end,
  use = function(run, l)
    local secs = ({5, 6.5, 8})[l]
    local at = gear.me()
    local b = run.keep(gear.prop(dome(), {at = at, scale = .01, picture = pack.art("models/market_bubble.png"), shadow = false}))
    local wob, touch = 0, {}
    gear.sound("ProtectiveShield/ProtectiveShield_Meta", at)
    danger.grace(.3)
    run.tick = function(dt)
      at = gear.me()
      if not at then return run.over() end
      run.safe()
      wob = max(0, wob - dt * 2.5)
      local grow = pop_in(run.t / .4)
      local last = secs - run.t
      local shake = last < 1 and .05 * sin(run.t * 50) * (1 - last) + .14 * (1 - last) or 0
      local r = (1 + shake) * grow
      local w = wob * .12 * sin(run.t * 30)
      local cam = zcore.quick.camera()
      local look = cam and cam:GetCameraRotation() or {Yaw = 0, Pitch = -50}
      b.x, b.y, b.z = at.X, at.Y, at.Z + 12
      b.yaw, b.pitch = look.Yaw + 180, -look.Pitch            -- the painted side always faces the camera
      b.sx, b.sy, b.sz = r * 1.35, r * 1.35 * (1 + w), r * 1.35 * (1 - w + .03 * sin(run.t * 6))
      for _, e in ipairs(gear.near(at, 185)) do
        if (touch[e] or -1) < run.t then
          touch[e] = run.t + .4
          wob = 1
          gear.sound("BaseballBat/BaseballBat_Hit_Meta", {X = e.x, Y = e.y, Z = e.h}, .8, 1.5)
          ui.pop({X = (e.x + at.X) / 2, Y = (e.y + at.Y) / 2, Z = e.h + 20}, ({"BOING", "BOINK", "SPROING"})[rnd(3)], {color = {1, .5, .72}, size = 26})
          run.hit(e, ({.25, .35, .5})[l], {from = at, speed = 820, fly = 330, up = 420})
        end
      end
      if run.t > secs then
        ring({X = at.X, Y = at.Y, Z = at.Z - 50}, 480, {1, .4, .65}, .4)
        fx.burst(at, {shape = {"splat", "drop", "splat3"}, colors = {{.85, .25, .42}, {.95, .42, .58}}, count = 34, clump = 2, speed = {450, 950}, up = .9, gravity = 900, life = {.5, .9}, size = {30, 60}})
        for i = 1, 4 do local a = i * 1.57 + rnd() fx.splat({X = at.X + cos(a) * 170, Y = at.Y + sin(a) * 170, Z = at.Z - 50}, {shape = "splat3", color = {.62, .18, .30}, size = 130 + rnd(0, 60), life = 7, wet = .8}) end
        gear.sound("BoomerExplosion/BoomerDeath", at, 1, 1.4)
        zcore.camera.shake(1, .3)
        run.blast(at, 430, ({1.1, 1.6, 2.4})[l], {speed = 1000, fly = 520, up = 560})
        return run.over()
      end
    end
  end})

---------------------------------------------------------------- 11. bowling
M.gadget("bowling", {name = "Split Happens", icon = "bowling", price = 28000, up = {34000, 56000}, cool = {30, 27, 24},
  joke = "Sixteen pounds of league night.",
  detail = "Rolls where you look, right through everything. Hit eight in one throw and it pays.",
  facts = function(l) return {{"Damage", ({250, 320, 400})[l] .. "%"}, {"Comes back", l == 1 and "No" or l == 2 and "Once" or "Twice"}, {"Strike", ({8, 8, 8})[l] .. " hits: $" .. ({150, 300, 600})[l]}} end,
  use = function(run, l)
    local at, yaw = M.spot(110, 75)
    local R = ({62, 72, 82})[l]
    local p = run.prop("bowling", {at = up(at, R), scale = .01})
    local x, y, z, speed, free, nx, ny, bounces, gone, look = at.X, at.Y, at.Z, 1150, 0, nil, nil, l - 1, 0, 0
    local hit, n, axis = {}, 0, 0
    gear.sound("Grenade/GrenadeThrow_Meta", at, 1, .6)
    run.ending = function() fx.burst({X = x, Y = y, Z = z + R}, {preset = "stars", count = 12}) end
    run.tick = function(dt)
      local d = speed * dt
      gone, look = gone + d, look - dt
      if look <= 0 then
        look = .07
        free, nx, ny = gear.wall({X = x, Y = y, Z = z + 55}, yaw, 300)
        z = gear.ground(x, y, z + 40) or z
        fx.burst({X = x, Y = y, Z = z + 8}, {preset = "dust", count = 1, speed = {20, 60}, size = {40, 70}, rank = .7})
      end
      free = free - d
      if nx and free < R then
        if bounces <= 0 then
          zcore.camera.shake(.8, .25) gear.sound("Grenade/GrenadeBounceMeta", {X = x, Y = y, Z = z}, 1, .5) poof({X = x, Y = y, Z = z}, 12)
          return run.over()
        end
        bounces = bounces - 1
        local vx, vy = cos(rad(yaw)), sin(rad(yaw))
        local q = 2 * (vx * nx + vy * ny)
        yaw = deg(atan(vy - q * ny, vx - q * nx))
        for _, e in ipairs(gear.near({X = x, Y = y}, 1400)) do     -- a little help
          local a = yaw_to(x, y, e.x, e.y)
          if cos(rad(a)) * nx + sin(rad(a)) * ny > .2 then yaw = a break end
        end
        look, nx, hit, gone = 0, nil, {}, gone * .4
        zcore.camera.shake(.6, .2) gear.sound("Grenade/GrenadeBounceMeta", {X = x, Y = y, Z = z}, 1, .5)
        fx.burst({X = x, Y = y, Z = z + R}, {preset = "sparks", count = 12})
      end
      x, y = x + cos(rad(yaw)) * d, y + sin(rad(yaw)) * d
      p.x, p.y, p.z, p.s = x, y, z + R, R / 50 * pop_in(run.t / .2)
      p.yaw, p.pitch = yaw, p.pitch - deg(d / R)
      for _, e in ipairs(gear.near({X = x, Y = y}, R + 48)) do
        if not hit[e] then
          hit[e] = true
          n = n + 1
          local at_ = {X = e.x, Y = e.y, Z = e.h}
          local side = (cos(rad(yaw)) * (e.y - y) - sin(rad(yaw)) * (e.x - x)) >= 0 and 1 or -1
          gear.sound("BaseballBat/BaseballBat_Hit_Meta", at_, 1, .8 + n * .06)
          fx.burst(at_, {solid = M.model("pin"), count = 2, size = {.35, .5}, speed = {380, 620}, up = 1.6, gravity = 1200, life = {.8, 1.2}, floor = z + 6, bounce = .4, spin = {-700, 700}})
          fx.burst(at_, {shape = "pow", color = {1, .85, .3}, glow = 1.6, count = 1, exact = true, speed = 0, gravity = 0, life = .25, size = 110, spin = {-40, 40}})
          run.hit(e, ({2.5, 3.2, 4})[l], {from = {X = e.x - cos(rad(yaw + 32 * side)) * 100, Y = e.y - sin(rad(yaw + 32 * side)) * 100}, speed = 900, fly = 540, up = 620})
          if n == 8 then
            local cash = ({150, 300, 600})[l]
            M.S.strikes = M.S.strikes + 1
            money.add(cash)
            ui.banner("STRIKE!", "+$" .. cash, {seconds = 1.4, size = 96})
            gear.sound("Applause/Applause_Meta")
            bus.emit("market_strike")
          end
        end
      end
      if gone > 1300 and bounces > 0 then                       -- no wall in sight: it comes back by itself, like at the bowling alley
        for k, e in ipairs(gear.near({X = x, Y = y}, 2200)) do
          if k > 6 then break end
          local a = yaw_to(x, y, e.x, e.y)
          if select(2, gear.wall({X = x, Y = y, Z = z + 55}, a, e.d)) == nil then
            yaw, bounces, gone, look, hit = a, bounces - 1, 0, 0, {}
            gear.sound("Grenade/GrenadeThrow_Meta", {X = x, Y = y, Z = z}, 1, .5)
            break
          end
        end
      end
      if gone > 2600 then return run.over() end
    end
  end})

---------------------------------------------------------------- 12. the bait
M.gadget("pinata", {name = "Pinata of Doom", icon = "pinata", price = 24000, up = {30000, 52000}, cool = {44, 40, 36},
  joke = "It is nobody's lucky day.",
  detail = "They all run over and hit it with their faces. It is not filled with candy. Not only.",
  facts = function(l) return {{"Lasts", ({6, 7, 8})[l] .. " s or 14 hits"}, {"Reach", ({9, 10.5, 12})[l] .. " m"}, {"Surprise", ({250, 320, 420})[l] .. "%"}, {"Candy", "Heals " .. ({10, 15, 20})[l] .. "%"}} end,
  use = function(run, l)
    local at, yaw = M.spot(240)
    local secs, reach = ({6, 7, 8})[l], ({900, 1050, 1200})[l]
    local p = run.prop("pinata", {at = at, yaw = yaw + 180, scale = .01})
    local hits, shake, kick, guests, nextbite = 0, 0, 0, {}, {}
    poof(at)
    gear.sound("Interface/Interface_Confirm_Meta", at)
    run.ending = function() for e in pairs(guests) do gear.free(e) end end
    local function run_over(e, h, dt)
      local dx, dy = at.X - e.x, at.Y - e.y
      local d = max(1, sqrt(dx * dx + dy * dy))
      h.yaw = deg(atan(dy, dx))
      if d > h.far then
        local v = min(680, 200 + d * 2)
        h.vx, h.vy, h.pitch, h.roll, h.lift = dx / d * v, dy / d * v, -10, 6 * sin(run.t * 14 + h.k), 0
      else                                                    -- headbutts
        local s = (run.t * 1.7 + h.k) % 1
        local b = s < .3 and sin(s / .3 * pi) or 0
        h.vx, h.vy = (d < h.far - 30 and -dx * 3 or 0), (d < h.far - 30 and -dy * 3 or 0)
        h.pitch, h.lift, h.roll = -38 * b, 16 * b, 0
        if s < h.last then hits, shake, kick = hits + 1, 1, h.yaw fx.burst(up(at, 80), {shape = {"confetti", "paper"}, colors = {{.9, .2, .3}, {.2, .7, .8}, {.95, .75, .15}, {.35, .75, .25}}, count = 6, speed = {160, 360}, gravity = 500, life = {.5, .9}, size = {14, 26}}) gear.sound("BaseballBat/BaseballBat_Hit_Meta", at, .7, 1.2) end
        h.last = s
      end
    end
    run.tick = function(dt)
      shake = max(0, shake - dt * 3)
      local k = .85 * pop_in(run.t / .3)
      local late = max(0, 1 - (secs - run.t) / 1.2)
      k = k * (1 + .22 * late + .06 * late * sin(run.t * 45))
      p.s = k
      p.pitch, p.roll = 22 * shake * sin(run.t * 26), 14 * shake * cos(run.t * 21) + 4 * sin(run.t * 6)
      p.z = at.Z + 10 * math.abs(sin(run.t * 6))
      for _, e in ipairs(gear.near(at, reach)) do
        if not guests[e] and not e.boss and gear.hold(e, secs, run_over) then
          guests[e] = true
          e.hold.k, e.hold.far, e.hold.last = rnd(), 95 + rnd() * 70, 1
        elseif guests[e] and not e.hold then guests[e] = nil end
      end
      if run.t > secs or hits >= 14 then
        for e in pairs(guests) do gear.free(e) end
        guests = {}
        ring(at, 520, {1, .6, .8}, .45)
        fx.play("Explosion", up(at, 40), {scale = 1})
        fx.burst(up(at, 90), {solid = {M.model("candy0"), M.model("candy1"), M.model("candy2")}, count = 30, size = {.8, 1.3}, speed = {350, 850}, up = 1.5, gravity = 1100, life = {1.2, 1.9}, floor = at.Z + 10, bounce = .45, spin = {-600, 600}})
        fx.burst(up(at, 90), {shape = {"confetti", "paper"}, colors = {{.9, .2, .3}, {.2, .7, .8}, {.95, .75, .15}, {.35, .75, .25}}, count = 40, clump = 4, speed = {400, 900}, up = 1.6, gravity = 260, drag = 2.2, life = {1, 1.8}, size = {20, 36}, sway = 60})
        fx.splat(at, {shape = "scorch", color = {.05, .04, .04}, size = 420, life = 9, wet = 0})
        zcore.camera.shake(1.8, .5)
        gear.sound("RocketLauncher/RPG_Explosion_Meta", at) gear.sound("Applause/Applause_Meta", at, .7)
        run.blast(at, 470, ({2.5, 3.2, 4.2})[l], {style = "explode", speed = 1000, fly = 600, up = 700})
        for _, q in ipairs(danger.players()) do                  -- sugar for everybody close enough
          local w = q:K2_GetActorLocation()
          if (w.X - at.X) ^ 2 + (w.Y - at.Y) ^ 2 < 900 ^ 2 and q.CurrentHealth < q.MaxHealth then
            q.CurrentHealth = min(q.MaxHealth, q.CurrentHealth + q.MaxHealth * ({.10, .15, .20})[l]) q:UpdateHealthBar(false)
            fx.burst({X = w.X, Y = w.Y, Z = w.Z + 30}, {preset = "hearts", count = 5})
          end
        end
        return run.over()
      end
    end
  end})

---------------------------------------------------------------- the last thing money can buy
M.gadget("moon", {name = "The Moon", icon = "moon", price = 250000, up = {}, cool = {99999}, fixed = true, final = true,
  joke = "One small step for you. One last step for them.",
  detail = "The actual Moon. Once per mission it comes down to say hello to everybody. Then it lives in your town, on a leash.",
  facts = function() return {{"Uses", "Once per mission"}, {"Reach", "The whole street"}, {"Damage", "Yes"}, {"Bosses", "Half their health"}} end,
  use = function(run)
    local me = gear.me()
    local at = M.thickest(me, 700, 500) or me
    at = {X = (at.X + me.X) / 2 + 150, Y = (at.Y + me.Y) / 2, Z = gear.ground(at.X, at.Y, me.Z) or me.Z - 50}
    local moon = run.prop("moon", {at = up(at, 6000), scale = 5.2, yaw = 180})
    local FALL, REACH, said, dust = 2.4, 2300, false, 0
    danger.grace(6)
    ui.banner("THE MOON", "It is coming to say hello", {seconds = 2, color = {.85, .88, .95}})
    zcore.camera.shake(.8, 2.6)
    zcore.camera.look_at(at, 3.6)
    gear.sound("Helicopter/HelicopterTakeoff_Meta", me, 1, .5) gear.sound("Weather/Thunder_Meta")
    local warn = danger.warn({at = up(at, 50), radius = 620}, FALL, {color = {.34, .36, .46}, owner = "market"})
    run.ending = function() warn.off() end
    run.tick = function(dt)
      run.safe()
      dust = dust - dt
      if run.t < FALL then
        local k = run.t / FALL
        moon.z = at.Z + 470 + 5200 * (1 - k ^ 2.2)
        moon.yaw, moon.roll = 180 + 26 * sin(run.t * 1.6), 6 * sin(run.t * 2.2)
        if dust <= 0 then dust = .08 fx.burst(up(at, 10), {preset = "dust", count = 2, radius = 300 + 300 * k, speed = {200, 500}, size = {50, 110}}) end
        for _, e in ipairs(gear.near(at, REACH)) do              -- they feel it coming, and look up
          if not e.hold and not e.boss then gear.hold(e, FALL - run.t + .2, function(q, h) h.vx, h.vy, h.pitch, h.roll = h.vx * .9, h.vy * .9, 24, 5 * sin(run.t * 18 + q.a % 9) end) end
        end
      elseif not said then
        said = true
        zcore.camera.shake(4, 1.3)
        gear.sound("RocketLauncher/RPG_Explosion_Meta", at, 1, .55) gear.sound("BoomerExplosion/BoomerDeath", at, 1, .5)
        for i = 1, 3 do ring(at, 700 * i, {.8, .85, 1}, .35 + i * .2) end
        fx.play("Explosion", up(at, 60), {scale = 3})
        fx.burst(up(at, 30), {preset = "dust", count = 60, clump = 4, size = {110, 220}, speed = {700, 1700}, radius = 350, life = {.8, 1.5}})
        fx.burst(up(at, 60), {mesh = {"Dirt1", "Dirt2", "Dirt3"}, count = 24, size = {1, 2.4}, speed = {500, 1300}, up = 1.6, gravity = 1500, radius = 300, life = {1, 1.6}, floor = at.Z + 5, bounce = .3})
        fx.flash(at, {color = {.8, .85, 1}, power = 6, reach = 2600, seconds = .7, up = 300})
        fx.splat(at, {shape = "cracks", color = {.04, .04, .045}, size = 1500, life = 16, wet = 0})
        local n = 0
        for _, e in ipairs(gear.near(at, REACH)) do
          if e.boss then local v = gear.hp(e) if v then run.hit(e, max(3, v * .5 / gear.unit() / M.factor("power")), {from = at, speed = 900}) end
          elseif run.hit(e, 60, {from = at, speed = 900 + rnd(0, 500), up = 700 + rnd(0, 500), style = e.d < 600 and "explode" or "normal"}) then n = n + 1 end
        end
        ui.banner(n > 0 and n .. " zombies met the Moon" or "Nobody was home", n > 0 and "None of them liked it" or "The Moon is a little hurt", {seconds = 2.4, color = {.85, .88, .95}, size = 72})
        bus.emit("market_moon", n)
      else
        local q = run.t - FALL
        local w = math.exp(-q * 3) * cos(q * 15)
        moon.sx, moon.sy, moon.sz = 5.2 * (1 + .12 * w), 5.2 * (1 + .12 * w), 5.2 * (1 - .16 * w)
        moon.z = at.Z + 470 - 60 * math.exp(-q * 4)
        moon.yaw = 180 + 40 * sin(q * 3) * min(1, q)
        if q > 2.2 then
          local g = q - 2.2
          moon.z = moon.z + 1900 * g ^ 2.4
          moon.roll = moon.roll + 50 * dt
          if g > 1.7 then return run.over() end
        end
      end
    end
  end})
