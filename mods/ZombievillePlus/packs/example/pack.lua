-- Example pack: two original creatures and a repainted zombie with a crown. Copy this folder to start a new pack.
local zcore, pack = ...
local fx = zcore.fx

zcore.zombies.define("gentleman_spider", {
  base = "Basic", creature = pack.art("spider"),
  health = 1.6, speed = 1.15, money = 2, chance = 0.10, min_level = 2,
  on_attack = function(rec) fx.burst(rec.pos(), {preset = "stars", count = 3}) end,
})
zcore.zombies.define("slime", {
  base = "Slow", creature = pack.art("slime"),
  health = 1.2, chance = 0.15, min_level = 1,
  on_hit = function(rec) fx.burst(rec.pos(), {preset = "slime", count = 6}) end,
  on_death = function(rec) fx.burst(rec.pos(), {preset = "slime", count = 26}) end,
})
zcore.zombies.define("lava_king", {
  base = "Slow", skin = pack.art("lava.png"), wear = {{pack.art("crown"), "Head"}},
  scale = 1.5, health = 6, damage = 2, money = 10, chance = 0, boss = true,
  on_tick = function(rec, dt)
    rec.data.t = (rec.data.t or 0) + dt
    if rec.data.t > .35 then rec.data.t = 0 fx.burst(rec.pos(), {preset = "sparks", count = 2}) end
  end,
})
