-- The fight: what you see when something is hit, dies, blows up or drops money. Everything is chunky and quick, and gets out of the
-- way again within a second, so the zombies stay readable. Pieces that lie on the ground are few and small.
local J = ...
local zcore, bus, fx, hooks = J.zcore, J.zcore.bus, J.zcore.fx, J.zcore.hooks
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local rnd, sin, cos, max, min, sqrt, floor = math.random, math.sin, math.cos, math.max, math.min, math.sqrt, math.floor
local F = {hits = 0, kills = 0, booms = 0, seen = {}}
J.fight = F
local function art(n) return J.pack.art("juice_" .. n) end
local BONES, MEAT = {art("bone"), art("rib"), art("bone"), art("tooth")}, {"Chunk1", "Chunk2", "Chunk3", "Chunk4", "Chunk5", "Chunk6"}
local METAL, WOOD, ICE = {art("scrap"), art("nut"), art("plank")}, {art("plank")}, {art("shard")}
local BLOOD, DARK = {{.42, .02, .03}, {.55, .05, .05}, {.28, .01, .02}}, {.17, .012, .016}
-- What it bleeds. A zombie type may say blood = {{r, g, b}, ...} in zombies.define (slime, oil, snow ...) and stain = {r, g, b}.
-- What falls out of it: bits = {"path/of/model", ...} instead of bones.
local blood, stain, bits = BLOOD, DARK, BONES
local GOO, FROST, ZAP, FIRE = {{.24, .55, .10}, {.42, .75, .16}}, {{.60, .86, 1}, {.86, .97, 1}}, {{.35, .75, 1}, {.90, 1, 1}}, {{1, .42, .08}, {1, .66, .20}, {1, .26, .05}}

local function at(p, dx, dy, dz) return {X = p.X + (dx or 0), Y = p.Y + (dy or 0), Z = p.Z + (dz or 0)} end
local B = fx.burst

---------------------------------------------------------------- where shots and blows land
-- EBaseWeapon -> what kind of weapon it is
local KIND = {}
for kind, l in pairs({bullet = {1, 2, 6, 7, 8, 14, 15, 16, 17, 27, 31}, shot = {3, 9, 10, 30}, blunt = {4, 11}, blade = {5, 12, 13, 24}, ice = {20, 38}, fire = {22, 23, 25}, zap = {26, 28, 29, 32, 33}, boom = {18, 19, 21, 34, 35, 36, 37}, heal = {39}}) do for _, n in ipairs(l) do KIND[n] = kind end end
F.KIND = KIND
local BLAST = {[18] = {1.05, "boom"}, [19] = {.95, "boom"}, [20] = {.95, "ice"}, [21] = {1, "boom"}, [22] = {.85, "fire"}, [26] = {.5, "zap"}, [29] = {.6, "zap"}, [35] = {.95, "boom"}, [36] = {.55, "boom"}}
local BIG = {[7] = true, [16] = true, [17] = true, [30] = true, [11] = true} -- Deagle, sniper, revolver, slug, sledge: a size larger
local SPRAY = {shape = {"drop", "splat", "drop"}, colors = blood, count = 5, clump = 5, size = {15, 24}, spread = .35, speed = {260, 420}, gravity = 900, drag = 1.2, life = {.28, .42}}
local PUFF = {shape = "pow", soft = true, color = {1, .92, .72}, glow = 1.8, count = 1, size = 42, speed = 0, gravity = 0, spin = 0, life = .09, grow = .6}
local heat, big_heat = 0, 0                               -- how much was hit just now: when it is a lot, each hit shows less
local hit = {}
function hit.bullet(p, d, big)
  SPRAY.dir, SPRAY.size, SPRAY.rank = d, big and {24, 36} or {15, 24}, .8
  B(p, SPRAY)
  PUFF.size, PUFF.rank = big and 78 or 42, .7
  B(p, PUFF)
  if rnd() < (big and .7 or .14) then B(p, {solid = {art("tooth"), art("bone")}, count = 1, size = {.5, .7}, dir = d, spread = .5, speed = {220, 380}, gravity = 950, life = {.9, 1.2}, spin = {-700, 700}, floor = p.Z - 36, bounce = .45, stay = .6, rank = .5, shadow = false}) end
end
function hit.shot(p, d)
  B(p, {shape = {"drop", "splat2", "splat"}, colors = blood, count = 12, clump = 6, size = {20, 32}, dir = d, spread = .55, speed = {300, 560}, gravity = 950, life = {.32, .5}, rank = .8})
  PUFF.size, PUFF.rank = 90, .7
  B(p, PUFF)
  if rnd() < .6 then B(p, {mesh = MEAT, count = 1, size = {.5, .8}, dir = d, spread = .5, speed = {260, 460}, gravity = 950, life = 1.2, spin = {-600, 600}, floor = p.Z - 38, bounce = .35, stay = .5, rank = .55}) end
end
function hit.blunt(p, d, big)                             -- comic book: a big star, small stars, a tooth
  B(p, {shape = "pow", colors = {{1, .86, .22}, {1, .55, .12}}, glow = 1.5, count = 1, size = big and 190 or 135, speed = 0, gravity = 0, spin = {-40, 40}, life = .22, grow = .25})
  B(p, {shape = "star5", colors = {{1, .92, .5}, {1, 1, .9}}, glow = 1.6, count = big and 6 or 4, size = {17, 27}, dir = {X = d.X, Y = d.Y, Z = .7}, spread = .8, speed = {260, 420}, gravity = 700, life = {.4, .65}, spin = {-400, 400}, rank = .7})
  B(p, {solid = {art("tooth")}, count = big and 3 or 1, size = {.7, 1}, dir = {X = d.X, Y = d.Y, Z = .9}, spread = .5, speed = {260, 460}, gravity = 950, life = 1.4, spin = {-800, 800}, floor = p.Z - 48, bounce = .5, stay = .9, rank = .6, shadow = false})
  J.shake(big and .55 or .28, big and .2 or .12)
end
function hit.blade(p, d)
  B(p, {shape = "slash", soft = true, color = {.92, .97, 1}, glow = 2.2, count = 1, size = {130, 170}, speed = 0, gravity = 0, spin = {500, 900}, life = .15, fade = true, rank = .8})
  SPRAY.dir, SPRAY.size, SPRAY.rank = {X = d.X, Y = d.Y, Z = .45}, {18, 30}, .8
  B(p, SPRAY)
  J.shake(.14, .1)
end
function hit.ice(p, d)
  B(p, {shape = {"flake", "ember"}, colors = FROST, glow = 1.6, count = 8, clump = 4, size = {13, 24}, dir = d, spread = .7, speed = {120, 300}, gravity = 240, life = {.35, .6}, rank = .7})
  B(p, {solid = ICE, count = 1, size = {.4, .7}, dir = {X = d.X, Y = d.Y, Z = .6}, spread = .6, speed = {180, 320}, gravity = 900, life = 1, spin = {-500, 500}, floor = p.Z - 44, bounce = .4, stay = .6, rank = .5, shadow = false})
end
function hit.fire(p, d)
  B(p, {shape = "flame", soft = true, colors = FIRE, glow = 2.4, count = 3, clump = 3, size = {30, 50}, speed = {30, 90}, up = 2, gravity = -260, life = {.25, .45}, spin = {-60, 60}, rank = .7})
  B(p, {shape = "ember", soft = true, colors = FIRE, glow = 6, count = 5, clump = 5, size = {7, 13}, speed = {120, 260}, up = 2, gravity = -80, drag = 1, life = {.4, .8}, rank = .6})
end
function hit.zap(p)
  B(p, {shape = "bolt", soft = true, colors = ZAP, glow = 4, count = 4, clump = 4, size = {22, 38}, speed = {60, 160}, gravity = 0, drag = 4, life = {.10, .2}, rank = .7})
  B(p, {shape = "shock", soft = true, colors = ZAP, glow = 2.5, count = 1, size = 70, speed = 0, gravity = 0, spin = 0, life = .2, grow = 1.5, fade = true, rank = .7})
end
hit.boom = hit.shot
function hit.heal(p) B(p, {preset = "hearts", count = 5}) end

local function on_hit(kind, big, p, d)
  F.hits = F.hits + 1
  if not J.set.hits then return end
  if heat > 7 then return end                             -- a minigun into a crowd: a dozen of these a second are enough
  heat = heat + (kind == "bullet" and 1 or 1.6)
  blood = BLOOD
  for _, r in ipairs(zcore.zombies.live) do               -- whose blood is it? Only types that ask for it cost a look
    if r.def.blood and r.z:IsValid() then local q = r.z:K2_GetActorLocation() if (q.X - p.X) ^ 2 + (q.Y - p.Y) ^ 2 < 130 * 130 then blood = r.def.blood break end end
  end
  SPRAY.colors = blood
  hit[kind](p, d, big)
end
local function on_ricochet(p, d)                          -- a bullet meets a wall, a car, a lamp post
  if not J.set.hits or big_heat > 6 then return end
  big_heat = big_heat + 1
  B(p, {shape = "ray", soft = true, colors = {{1, .72, .30}, {1, .90, .60}}, glow = 5, count = 1, size = {34, 54}, speed = 0, gravity = 0, spin = {-900, 900}, life = .08, rank = .7})
  B(p, {shape = "ember", colors = {{1, .62, .18}, {1, .86, .45}}, glow = 7, count = 8, clump = 4, size = {6, 11}, dir = {X = d.X, Y = d.Y, Z = .5}, spread = .6, speed = {240, 480}, gravity = 1000, life = {.25, .45}, rank = .6})
  B(p, {shape = "cloud", soft = true, color = {.40, .38, .36}, alpha = .35, count = 1, size = {34, 48}, speed = {20, 50}, gravity = -30, drag = 3, life = {.4, .6}, grow = 1, fade = true, rank = .5})
end
-- Every weapon blueprint tells us itself where it hit. Its class exists only once somebody holds the weapon, so we look at the hands.
local function vec(a) local v = a:get() return {X = v.X, Y = v.Y, Z = v.Z} end
local function listen(w)
  local cls = w:GetClass()
  local path, enum = cls:GetFullName():match("%S+$"), w.MyEnum
  if F.seen[path] then return end                       -- once a session: a hook stays when the level is loaded again
  F.seen[path] = true
  local kind, big = KIND[enum] or "bullet", BIG[enum]
  local function has(f) local o = StaticFindObject(path .. ":" .. f) return o and o:IsValid() end
  local owner = bus.owner bus.owner = "juice"
  if has("WeaponHitEvent") then hooks.on(path .. ":WeaponHitEvent", function(_, loc, dir, first, ice)
    local p, d = vec(loc), vec(dir)
    J.life.noise()
    local b = BLAST[enum]                                 -- things that fly first: this is the place where they go off
    if b then F.last_blast = {enum, p.X, p.Y, p.Z} F.boom(p, b[1], b[2]) return end
    on_hit(ice and ice:get() == true and "ice" or kind, big, p, d)
  end) end
  if has("RicochetEvent") then hooks.on(path .. ":RicochetEvent", function(_, loc, dir)
    local p = vec(loc)
    if enum == 36 then F.boom(p, .55, "boom") else on_ricochet(p, vec(dir)) end
  end) end
  if has("DelayedWeaponHitEvent") then hooks.on(path .. ":DelayedWeaponHitEvent", function(_, loc) F.boom(vec(loc), .9, "boom") end) end -- the crossbow's bolt
  bus.owner = owner
end

---------------------------------------------------------------- explosions
-- boom(where, size, kind): where on or a little above the ground; size 1 = a grenade; kind boom ice zap fire
local LAST = {}
function F.boom(p, size, kind)
  if not J.set.explosions then return end
  for i = #LAST, 1, -1 do local l = LAST[i] if bus.now - l[1] > .12 then table.remove(LAST, i) elseif (l[2].X - p.X) ^ 2 + (l[2].Y - p.Y) ^ 2 < 150 * 150 then return end end
  LAST[#LAST+1] = {bus.now, p}
  if #LAST > 4 then return end
  F.booms = F.booms + 1
  local s, foot = size or 1, p.Z
  local x, y, z = J.me()
  if x and math.abs(z - p.Z) < 90 then foot = z + 2 end   -- the street is flat: our own feet know where it is
  local g = {X = p.X, Y = p.Y, Z = foot}
  local C = kind == "ice" and FROST or kind == "zap" and ZAP or FIRE
  local hot = C[1]
  J.flash(g, {color = kind == "ice" and {.6, .85, 1} or kind == "zap" and {.4, .75, 1} or {1, .55, .22}, power = 3.2 * s, reach = 1500 * sqrt(s), seconds = .4, up = 130})
  J.life.noise()
  J.shake(1.05 * s * (x and max(.25, 1 - sqrt((p.X - x) ^ 2 + (p.Y - y) ^ 2) / 2200) or 1), .4)
  J.picture.kick{light = {1.25, 1.12, .95, 1}, seconds = .22}
  -- the wave along the ground, and the dust behind it
  B(g, {shape = "shock", soft = true, ground = true, color = hot, glow = 3, count = 1, size = 170 * s, speed = 0, gravity = 0, spin = 0, life = .30, grow = 2.6, fade = true, lift = 6})
  B(g, {shape = "dustring", soft = true, ground = true, color = kind == "ice" and {.62, .74, .85} or {.33, .29, .26}, alpha = .6, count = 1, size = 230 * s, speed = 0, gravity = 0, spin = {-20, 20}, life = .8, grow = 2, fade = true, lift = 8, rank = .9})
  -- a white core, then the ball of fire
  B(g, {shape = "glow", soft = true, color = {1, .92, .75}, glow = 6, count = 1, size = 420 * s, speed = 0, gravity = 0, spin = 0, life = .13, lift = 110})
  B(g, {shape = kind == "ice" and {"cloud", "flakes"} or kind == "zap" and {"bolt", "rays"} or {"puff", "flame", "puff2"}, colors = C, glow = kind == "ice" and 1.2 or 2.6, count = 24, clump = 6, wide = .8, size = {105 * s, 165 * s}, speed = {130 * s, 340 * s}, up = 1.3, gravity = -120, drag = 5, life = {.32, .56}, spin = {-90, 90}, lift = 125 * s, soft = kind ~= "boom"})
  -- smoke that hangs around
  if kind ~= "zap" then B(g, {shape = {"cloud", "smoke"}, soft = true, colors = kind == "ice" and {{.72, .84, .95}, {.60, .72, .85}} or {{.085, .08, .085}, {.17, .155, .15}}, alpha = .55, count = 15, clump = 5, wide = .9, size = {100 * s, 170 * s}, speed = {60, 170}, up = 1.6, gravity = -70, drag = 2.2, life = {1.3, 2.3}, grow = .9, fade = true, spin = {-30, 30}, lift = 60 * s, rank = .8}) end
  -- sparks and rubble
  B(g, {shape = kind == "ice" and "flake" or "ember", colors = C, glow = kind == "ice" and 1.4 or 7, count = 20, clump = 4, size = {9, 18}, speed = {380 * s, 820 * s}, up = 1.6, gravity = 1000, drag = .8, life = {.5, .95}, lift = 30, rank = .8})
  if kind == "ice" then B(g, {solid = ICE, count = 5, size = {.6, 1.2}, speed = {240, 520}, up = 1.8, gravity = 1000, life = 1.6, spin = {-500, 500}, floor = foot + 6, bounce = .4, stay = 1.4, rank = .6})
  elseif kind ~= "zap" then B(g, {solid = METAL, count = 3 + 2 * s, size = {.7, 1.2}, speed = {280, 640}, up = 2, gravity = 1050, life = 2, spin = {-700, 700}, floor = foot + 5, bounce = .42, stay = 1.6, rank = .6, lift = 20}) end
  J.splat(g, {shape = kind == "ice" and "flake" or "scorch", color = kind == "ice" and {.55, .75, .9} or {.018, .015, .015}, size = 360 * s, life = 16, wet = kind == "ice" and .9 or .05, alpha = kind == "ice" and .7 or .95})
end

---------------------------------------------------------------- deaths
-- a soul leaves for good. Rare, small, and very sorry about everything.
local function soul(p)
  B(at(p, 0, 0, 30), {shape = "ghost", soft = true, color = {.70, .92, 1}, glow = 1.1, alpha = .62, count = 1, size = {50, 62}, speed = {40, 60}, up = 6, gravity = -46, drag = .2, sway = 46, spin = 0, life = {1.7, 2.3}, fade = true, rank = .6, exact = true})
end
local die = {}
F.die = die -- for tests
function die.normal(p, foot, big)
  B(p, {shape = {"drop", "splat", "splat2"}, colors = blood, count = big and 24 or 12, clump = 6, size = {24, 40}, speed = {200, 430}, up = 1.5, gravity = 1000, life = {.4, .65}, rank = .8})
  B(p, {solid = bits, count = big and 6 or 2, size = {.7, 1.05}, speed = {200, 420}, up = 2, gravity = 1000, life = 1.6, spin = {-700, 700}, floor = foot + 6, bounce = .42, stay = 1.8, rank = .6})
  if bits == BONES and rnd() < .22 then B(p, {solid = {art("eye")}, count = 1, size = .85, speed = {160, 330}, up = 3, gravity = 900, life = 2, spin = {-500, 500}, floor = foot + 8, bounce = .66, stay = 2, rank = .6}) end
  if rnd() < .10 then soul(p) end
end
function die.explode(p, foot, big)
  B(p, {shape = {"splat", "splat2", "drop"}, colors = blood, count = big and 36 or 24, clump = 6, wide = 1.1, size = {30, 52}, speed = {260, 620}, up = 1.5, gravity = 1050, life = {.45, .75}, rank = .85})
  B(p, {mesh = MEAT, count = big and 7 or 4, size = {.7, 1.15}, speed = {260, 560}, up = 2.2, gravity = 1050, life = 1.8, spin = {-600, 600}, floor = foot + 6, bounce = .35, stay = 1.6, rank = .65})
  B(p, {solid = bits, count = 3, size = {.8, 1.1}, speed = {260, 520}, up = 2.4, gravity = 1050, life = 1.8, spin = {-800, 800}, floor = foot + 6, bounce = .45, stay = 2, rank = .6})
  if bits == BONES then B(p, {solid = {rnd() < .5 and art("skull") or art("eye")}, count = 1, size = .8, speed = {200, 360}, up = 4, gravity = 900, life = 2.2, spin = {-420, 420}, floor = foot + 13, bounce = .55, stay = 2.4, rank = .6}) end
end
function die.burn(p, foot)
  B(p, {shape = "ember", soft = true, colors = FIRE, glow = 6, count = 15, clump = 5, size = {8, 15}, speed = {60, 190}, up = 4, gravity = -170, drag = .8, sway = 40, life = {.8, 1.5}, rank = .7})
  B(p, {shape = "flame", soft = true, colors = FIRE, glow = 2.2, count = 6, clump = 3, size = {52, 80}, speed = {20, 70}, up = 3, gravity = -300, life = {.35, .6}, spin = {-40, 40}, rank = .75})
  B(p, {shape = {"cloud", "smoke"}, soft = true, color = {.05, .045, .045}, alpha = .5, count = 4, clump = 4, size = {60, 90}, speed = {20, 50}, up = 4, gravity = -80, life = {1.2, 1.9}, grow = 1, fade = true, rank = .6})
  if bits == BONES then B(p, {solid = {art("skull")}, count = 1, size = .7, speed = {40, 120}, up = 4, gravity = 900, life = 1.6, spin = {-260, 260}, floor = foot + 11, bounce = .4, stay = 2, rank = .55}) end
end
function die.axe(p, foot)                                 -- something important comes off and goes very high
  B(p, {shape = {"drop", "splat3", "splat"}, colors = blood, count = 12, clump = 6, size = {26, 44}, dir = {X = rnd() - .5, Y = rnd() - .5, Z = 1.5}, spread = .4, speed = {320, 560}, gravity = 1050, life = {.45, .7}, rank = .8})
  if bits == BONES then B(p, {solid = {art("skull")}, count = 1, size = .8, dir = {X = (rnd() - .5) * .5, Y = (rnd() - .5) * .5, Z = 1.6}, spread = .1, speed = {640, 800}, gravity = 1050, drag = .2, life = 3, spin = {-900, 900}, floor = foot + 13, bounce = .5, stay = 2, rank = .7, lift = 40}) end
  B(p, {solid = bits, count = 2, size = {.8, 1}, speed = {200, 400}, up = 2, gravity = 1000, life = 1.6, spin = {-700, 700}, floor = foot + 6, bounce = .4, stay = 1.6, rank = .55})
end
function die.freeze(p, foot, big)
  B(p, {solid = ICE, count = big and 11 or 7, size = {.6, 1.25}, speed = {180, 460}, up = 1.8, gravity = 1000, life = 1.6, spin = {-600, 600}, floor = foot + 6, bounce = .45, stay = 1.7, rank = .7})
  B(p, {shape = {"flake", "ember", "flakes"}, colors = FROST, glow = 1.6, count = 12, clump = 4, size = {15, 28}, speed = {110, 320}, up = 1.6, gravity = 200, drag = 2, life = {.6, 1.1}, rank = .7})
  B(p, {shape = "cloud", soft = true, color = {.70, .84, .96}, alpha = .4, count = 3, clump = 3, size = {70, 100}, speed = {20, 50}, gravity = 20, life = {.6, 1}, grow = .9, fade = true, rank = .6})
  J.flash(p, {color = {.55, .82, 1}, power = .9, reach = 600, seconds = .2})
end
function die.energy(p, foot)                              -- the x-ray moment: for a blink you see the bones
  B(p, {shape = "skull", soft = true, color = {.55, .92, 1}, glow = 4, count = 1, size = 120, speed = 0, gravity = 0, spin = 0, life = .24, fade = true, lift = 25})
  B(p, {shape = "bolt", soft = true, colors = ZAP, glow = 4.5, count = 9, clump = 3, size = {30, 54}, speed = {90, 260}, gravity = 0, drag = 4, life = {.14, .3}, rank = .75})
  B({X = p.X, Y = p.Y, Z = foot}, {shape = "shock", soft = true, ground = true, color = {.35, .75, 1}, glow = 2.6, count = 1, size = 110, speed = 0, gravity = 0, spin = 0, life = .35, grow = 2, fade = true, lift = 6, rank = .7})
  B(p, {solid = bits, count = 3, size = {.8, 1}, speed = {120, 300}, up = 3, gravity = 900, life = 1.5, spin = {-700, 700}, floor = foot + 6, bounce = .4, stay = 1.6, rank = .55})
  J.flash(p, {color = {.35, .72, 1}, power = 1.3, reach = 800, seconds = .22})
end
function die.volley(p, foot, big)
  die.explode(p, foot, big)
  B(p, {shape = "feather", colors = {{.70, .66, .58}, {.55, .50, .44}}, count = 5, size = {18, 26}, speed = {90, 240}, up = 2, gravity = 90, drag = 2, sway = 70, life = {1.4, 2.4}, spin = {-160, 160}, rank = .5})
end
local STAIN = {normal = {"splat", "splat2"}, explode = {"splat2", "splat"}, volley = {"splat2", "splat3"}, axe = {"splat3", "splat2"}}

-- time stands still for a moment: only alone, only when nobody else changed the speed of time. Real seconds bring it back.
local slow, slow_all, slow_to = 0, 0, .1
local function world_speed(v) local p = UEHelpers.GetPlayer() if p and p:IsValid() then GS:SetGlobalTimeDilation(p, v) end end
function F.stop_time(secs, to)
  if not J.set.freeze or not J.host() or #J.players() ~= 1 or slow > 0 then return end
  local p = UEHelpers.GetPlayer()
  if math.abs(GS:GetGlobalTimeDilation(p) - 1) > .01 then return end
  slow, slow_all, slow_to = secs, secs, to or .06
  world_speed(slow_to)
  F.stops = (F.stops or 0) + 1
end
bus.on("frame", function(dt)
  if slow <= 0 then return end
  slow = slow - dt
  local k = 1 - max(0, slow) / slow_all                   -- holds, then runs up again
  world_speed(slow <= 0 and 1 or k < .45 and slow_to or slow_to + (1 - slow_to) * ((k - .45) / .55) ^ 2)
end)
bus.on("stop", function() if slow > 0 then slow = 0 world_speed(1) end end)

local crowd, crowd_t, deaths = 0, 0, 0
bus.on("kill", function(rec, style)
  F.kills = F.kills + 1
  local z = rec.z
  if not (z and z:IsValid()) then return end
  local l = z:K2_GetActorLocation()
  local p = {X = l.X, Y = l.Y, Z = l.Z}
  local big = rec.boss or z.IsMiniBoss == true
  local foot = p.Z - 50 * (big and 1.5 or 1)
  local _, _, pz = J.me()
  if pz and math.abs(pz - foot) < 40 then foot = min(foot, pz + 14) end
  if bus.now - crowd_t > .3 then crowd = 0 end
  crowd, crowd_t = crowd + 1, bus.now
  bus.emit("juice_kill", p, style, rec)
  if J.set.deaths and deaths < 7 then
    deaths = deaths + 1
    local def = rec.def or {}
    blood, bits = def.blood or BLOOD, def.bits or BONES
    stain = def.stain or def.blood and {blood[1][1] * .45, blood[1][2] * .45, blood[1][3] * .45} or DARK
    local ok = die[style] or die.normal
    ok(p, foot, big)
    local s = STAIN[style]
    if s then J.splat({X = p.X, Y = p.Y, Z = foot}, {shape = s, color = stain, size = (big and 330 or 150) + rnd() * 90, life = 13, wet = .85, alpha = .92})
    elseif style == "burn" then J.splat({X = p.X, Y = p.Y, Z = foot}, {shape = "scorch", color = {.02, .017, .015}, size = 170, life = 12, wet = .05, alpha = .9})
    elseif style == "freeze" then J.splat({X = p.X, Y = p.Y, Z = foot}, {shape = "flake", color = {.50, .70, .85}, size = 180, life = 9, wet = 1, alpha = .6})
    elseif style == "energy" then J.splat({X = p.X, Y = p.Y, Z = foot}, {shape = "cracks", color = {.03, .05, .07}, size = 170, life = 10, wet = .3}) end
  end
  if big then F.big_kill(p, foot)
  elseif crowd == 4 then J.shake(.35, .2)            -- no slow motion for a crowd: in a horde it came over and over and felt like stutter
  elseif crowd == 8 then J.shake(.7, .3) end
end)
-- a boss goes down: the biggest moment of all
function F.big_kill(p, foot)
  local g = {X = p.X, Y = p.Y, Z = foot}
  F.stop_time(.55, .05)
  J.shake(2, .7)
  J.flash(g, {color = {1, .85, .6}, power = 5, reach = 2400, seconds = .7, up = 200})
  J.picture.kick{light = {1.6, 1.45, 1.3, 1}, sat = .5, seconds = .6}
  for i = 0, 2 do B(g, {shape = "shock", soft = true, ground = true, color = i == 1 and {1, .9, .6} or {1, .45, .2}, glow = 2, alpha = .6, count = 1, size = 200 + i * 90, speed = 0, gravity = 0, spin = 0, life = .45 + i * .12, grow = 2.4, fade = true, lift = 6}) end
  B(at(p, 0, 0, 40), {shape = "rays", soft = true, color = {1, .86, .5}, glow = 2.2, alpha = .38, count = 1, size = 520, speed = 0, gravity = 0, spin = 70, life = .6, grow = .3, fade = true})
  B(p, {shape = "star5", colors = {{1, .80, .2}, {1, .95, .6}}, glow = 2, count = 14, size = {24, 44}, speed = {300, 680}, up = 1.8, gravity = 700, life = {.8, 1.3}, spin = {-300, 300}, rank = .9})
  F.coins(p, foot, 12, true)
  soul(p)
end

---------------------------------------------------------------- money
function F.coins(p, foot, n, bills)
  if not J.set.coins then return end
  B(p, {solid = {art("coin")}, count = n, size = {.75, 1}, speed = {170, 380}, up = 3, gravity = 1000, life = 2, spin = {-900, 900}, floor = foot + 5, bounce = .55, stay = .7, rank = .7, shadow = false})
  if n >= 6 then B(at(p, 0, 0, 20), {shape = "spark", soft = true, color = {1, .93, .62}, glow = 4, count = 6, clump = 3, size = {14, 26}, speed = {60, 200}, gravity = 0, drag = 2, life = {.3, .6}, rank = .7}) end
  if bills then B(p, {solid = {art("bill")}, count = max(2, floor(n / 2)), size = {.8, 1.05}, speed = {140, 300}, up = 3.5, gravity = 190, drag = 1.6, sway = 60, life = {1.7, 2.6}, spin = {-240, 240}, floor = foot + 4, bounce = 0, stay = .8, rank = .7, shadow = false}) end
end
local usual, money_t, money_n = nil, 0, 0
hooks.on("/Game/Blueprints/MoneyPickups/BP_MoneyPickup.BP_MoneyPickup_C:SpawnFinish", function(self)
  if not J.set.coins then return end
  local m = self:get()
  local v, l = m.MoneyValue, m:K2_GetActorLocation()
  usual = usual and usual + (v - usual) * .06 or v        -- what an ordinary zombie drops at this level
  F.money = {v, usual}
  if bus.now - money_t > .5 then money_t, money_n = bus.now, 0 end
  money_n = money_n + 1
  if money_n > 6 then return end
  local rich = v > usual * 2.4 and v > 20
  F.coins({X = l.X, Y = l.Y, Z = l.Z + 25}, l.Z - 8, rich and 10 or 2, rich)
end)

---------------------------------------------------------------- the player's feet
local feet = {}
local function step_feet(dt)
  if not J.set.dust or J.where() == "town" then return end
  for i, p in ipairs(J.players()) do
    local l, f = p:K2_GetActorLocation(), feet[i]
    if not f then f = {x = l.X, y = l.Y, v = 0, t = 0} feet[i] = f end
    local dx, dy = l.X - f.x, l.Y - f.y
    local v = sqrt(dx * dx + dy * dy) / dt
    f.x, f.y, f.t = l.X, l.Y, f.t - dt
    if v > 3000 then v = 0 end                            -- was put somewhere else
    local e, floor_z = J.env, l.Z - 48
    local own = J.where() == "old"
    local wet, snow = own and e.wet > .7, own and e.snow > 0
    local color = snow and {.80, .86, .94} or wet and {.42, .50, .60} or {.36, .32, .28}
    if v > 640 and f.t <= 0 then                          -- sprinting
      f.t = .11
      local back = {X = -dx, Y = -dy, Z = 0}
      local n = sqrt(dx * dx + dy * dy) back.X, back.Y, back.Z = back.X / n, back.Y / n, .5
      if wet then B({X = l.X, Y = l.Y, Z = floor_z}, {shape = "drop", soft = true, color = {.55, .64, .75}, alpha = .8, count = 4, clump = 4, size = {8, 14}, dir = back, spread = .6, speed = {120, 220}, gravity = 900, life = {.2, .32}, rank = .6})
      else B({X = l.X, Y = l.Y, Z = floor_z + 12}, {shape = {"cloud", "puff"}, soft = true, color = color, alpha = snow and .7 or .42, count = 1, size = {34, 52}, dir = back, spread = .5, speed = {60, 130}, gravity = -30, drag = 3, life = {.4, .65}, grow = .9, fade = true, rank = .6}) end
    elseif f.v > 700 and v < 260 and dt > 0 then          -- stopped dead
      B({X = l.X, Y = l.Y, Z = floor_z}, {shape = "dustring", soft = true, ground = true, color = color, alpha = .5, count = 1, size = 80, speed = 0, gravity = 0, spin = 0, life = .45, grow = 1.5, fade = true, lift = 5})
    end
    f.v = f.v + (v - f.v) * min(1, dt * 14)
  end
end

---------------------------------------------------------------- things that explode by themselves
hooks.on("/Game/Environment/Props/BP_ExplosiveBarrel.BP_ExplosiveBarrel_C:DeathSequenceEvent", function(self)
  local l = self:get():K2_GetActorLocation()
  F.boom({X = l.X, Y = l.Y, Z = l.Z}, 1.35, "boom")
  if J.set.explosions then B({X = l.X, Y = l.Y, Z = l.Z + 30}, {mesh = {"Barrel1", "Barrel2", "Barrel3"}, count = 4, size = {.8, 1}, speed = {300, 620}, up = 2.6, gravity = 1050, life = 2.4, spin = {-500, 500}, floor = l.Z + 8, bounce = .45, stay = 2.5}) end
end)

---------------------------------------------------------------- the clock
local look = 0
bus.on("tick", function(dt)
  if dt <= 0 or not bus.ready then return end
  heat, big_heat, deaths = max(0, heat - dt * 24), max(0, big_heat - dt * 14), max(0, deaths - dt * 12)
  look = look - dt
  if look <= 0 then
    look = .5
    for _, p in ipairs(J.players()) do for i = 1, #p.EquippedWeapons do local w = p.EquippedWeapons[i] if w and w:IsValid() then listen(w) end end end
  end
  step_feet(dt)
end)
bus.on("level", function() feet, usual = {}, nil end)
-- have the usual pieces ready before the first shot, a few a frame, while the player is still in town
local warmed
bus.on("level", function() warmed = nil end)             -- a new level has empty pools again
bus.on("ready", function()
  if warmed or not fx.warm then return end
  warmed = true
  bus.after(2, function()
    for _, n in ipairs({"drop", "splat", "splat2"}) do fx.warm({shape = n, clump = 6}, 5) fx.warm({shape = n, clump = 5}, 4) end
    fx.warm({solid = BONES}, 10) fx.warm({solid = ICE}, 6) fx.warm({solid = {art("skull")}}, 2) fx.warm({solid = {art("eye")}}, 2) fx.warm({solid = METAL}, 6) fx.warm({solid = {art("coin")}}, 10) fx.warm({solid = {art("bill")}}, 4)
    fx.warm({mesh = MEAT}, 8) fx.warm({shape = "pow", soft = true}, 6) fx.warm({shape = "ember", clump = 4}, 6) fx.warm({shape = "ember", soft = true, clump = 5}, 6)
    for _, n in ipairs({"puff", "puff2", "flame"}) do fx.warm({shape = n, clump = 6, wide = .8}, 3) end
    for _, n in ipairs({"cloud", "smoke"}) do fx.warm({shape = n, clump = 5, wide = .9, soft = true}, 4) fx.warm({shape = n, soft = true}, 6) end
  end)
end)
