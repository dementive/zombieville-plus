-- Boss zombies. One file for each boss, the engine is zcore/bosses.lua. Bodies: art/creature_src/bosses.py, things they throw: art/model_src/bosses.py.
local zcore, pack = ...
local fx = zcore.fx
local S = {}                                                   -- small things that several bosses share
function S.art(...) local o = {} for i, n in ipairs({...}) do o[i] = pack.art("bosses_" .. n) end return table.unpack(o) end
function S.models(...) return {S.art(...)} end
-- a cartoon explosion
function S.bang(f, at, k)
  k = k or 1
  fx.play("Explosion", at, {scale = k})
  fx.burst(at, {preset = "sparks", count = math.floor(10 * k)})
  fx.splat(at, {shape = "scorch", color = {.05, .04, .04}, size = 150 * k, life = 10})
  fx.flash(at, {color = {1, .6, .25}, power = k, reach = 700})
  f.sound("RocketLauncher/RPG_Explosion_Meta", .5 + .4 * k, 1.15 - .15 * k, at)
  zcore.camera.shake(.35 * k, .3)
end
-- spread(n, r): n places around p, the first one is p itself
function S.around(p, i, n, r) if i == 0 then return p end local a = i / n * 6.283 + (p.a0 or 0) return {X = p.X + math.cos(a) * r, Y = p.Y + math.sin(a) * r, Z = p.Z} end

zcore.zombies.define("bosses_minion", {base = "Basic", health = .45, speed = 1.1, money = .3, chance = 0})
for _, b in ipairs({"clown", "snowman", "digger", "crab", "brain", "pumpkin", "mayor"}) do
  local file = io.open(pack.path .. "/" .. b .. ".lua", "r")
  if file then file:close() assert(loadfile(pack.path .. "/" .. b .. ".lua"))(zcore, pack, S) end
end
