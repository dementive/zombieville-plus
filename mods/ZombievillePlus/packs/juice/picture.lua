-- The picture: one post process component of our own on top of the game's. Taking it away brings the game's own look back exactly.
-- A mood of the weather can ask for its own colours (J.env.grade); everything glides from one look to the next.
-- The game fades to black with ColorGain, so we never touch that one.
local J = ...
local bus = J.zcore.bus
local UEHelpers = require("UEHelpers")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local P = {}
J.picture = P

-- name -> {neutral value of the game, our normal look}
local GAME = {sat = 1, contrast = 1, gamma = 1, temp = 6500, tint = {1, 1, 1}, shadow = {1, 1, 1, 1}, light = {1, 1, 1, 1}, bloom = 4, threshold = .5, vignette = .6}
P.LOOK = {sat = 1.10, contrast = 1.07, gamma = 1.02, temp = 6500, tint = {1, 1, 1}, shadow = {.93, .97, 1.12, 1}, light = {1.05, 1.01, .95, 1}, bloom = 4.6, threshold = .55, vignette = .72}
-- a short push of the picture from the fight: P.kick{sat = .4, light = {1.4, .8, .6, 1}, seconds = .3}
local kicks = {}
function P.kick(o) kicks[#kicks+1] = {o = o, t = 0, secs = o.seconds or .3} end

local comp, now, sent = nil, nil, {}
local function copy(t) local r = {} for k, v in pairs(t) do r[k] = type(v) == "table" and {table.unpack(v)} or v end return r end
local function mix(a, b, k)
  if type(a) == "table" then local r = {} for i = 1, #a do r[i] = a[i] + ((b[i] or a[i]) - a[i]) * k end return r end
  return a + (b - a) * k
end
local function far(a, b)
  if b == nil then return true end
  if type(a) == "table" then for i = 1, #a do if math.abs(a[i] - b[i]) > .003 then return true end end return false end
  return math.abs(a - b) > .002 * math.max(1, math.abs(a))
end
local function v4(x) if type(x) == "table" then return {X = x[1], Y = x[2], Z = x[3], W = x[4] or 1} end return {X = 1, Y = 1, Z = 1, W = x} end
local put = {
  sat = function(s, v) s.ColorSaturation = v4(v) end, contrast = function(s, v) s.ColorContrast = v4(v) end, gamma = function(s, v) s.ColorGamma = v4(v) end,
  temp = function(s, v) s.WhiteTemp = v end, tint = function(s, v) s.SceneColorTint = {R = v[1], G = v[2], B = v[3], A = 1} end,
  shadow = function(s, v) s.ColorGainShadows = v4(v) end, light = function(s, v) s.ColorGainHighlights = v4(v) end,
  bloom = function(s, v) s.BloomIntensity = v end, threshold = function(s, v) s.BloomThreshold = v end, vignette = function(s, v) s.VignetteIntensity = v end,
}
local function make()
  local a = J.holder()
  local c = a:AddComponentByClass(StaticFindObject("/Script/Engine.PostProcessComponent"), true, IDENT, false)
  if not (c and c:IsValid()) then return end
  c.bUnbound, c.bEnabled, c.Priority, c.BlendWeight = true, true, 5, 1
  local s = c.Settings
  for _, n in ipairs({"ColorSaturation", "ColorContrast", "ColorGamma", "WhiteTemp", "SceneColorTint", "ColorGainShadows", "ColorGainHighlights", "BloomIntensity", "BloomThreshold", "VignetteIntensity"}) do s["bOverride_" .. n] = true end
  comp, sent = c, {}
  now = copy(GAME)
end
function P.step(dt)
  if not (bus.ready and UEHelpers.GetPlayer():IsValid()) then return end
  local power = math.max(0, math.min(1, tonumber(J.set.picture) or 1))
  if not (comp and comp:IsValid()) then if power == 0 then return end make() if not comp then return end end
  local mood = J.env.grade or {}
  local k = P.snap and 1 or 1 - math.exp(-dt * 1.6)
  P.snap = nil
  local s
  for i = #kicks, 1, -1 do kicks[i].t = kicks[i].t + dt if kicks[i].t >= kicks[i].secs then table.remove(kicks, i) end end
  for name, own in pairs(GAME) do
    local want = mix(own, mood[name] or P.LOOK[name], power)
    now[name] = mix(now[name], want, k)
    local v = now[name]
    for _, q in ipairs(kicks) do if q.o[name] then v = mix(v, q.o[name], (1 - q.t / q.secs) ^ 2 * power) end end
    if far(v, sent[name]) then s = s or comp.Settings sent[name] = v put[name](s, v) end
  end
end
bus.on("frame", P.step)
bus.on("level", function() comp, now, kicks = nil, nil, {} end)
bus.on("stop", function() comp = nil end)
