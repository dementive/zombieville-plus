-- juice: everything that makes the game look and feel better. Hits, deaths, explosions, kill streaks (fight.lua, streaks.lua),
-- weather and small life on the old map (weather.lua, life.lua), and the picture itself (picture.lua).
-- Every part reads its settings each time it does something, so a change in the options is visible at once.
local zcore, pack = ...
local J = {zcore = zcore, pack = pack}
pack.api = J -- for tests and other packs: zcore.packs.loaded.juice.api

local DEFAULT = {
  particles = 1,        -- 0 .. 1.5   how many flying bits (0 = none)
  hits = true,          -- effects where a shot or a blow lands
  deaths = true,        -- bones, chunks and special deaths for fire, ice, energy ...
  explosions = true,    -- big layered explosions
  coins = true,         -- coins and bills fly when money drops
  dust = true,          -- dust, splashes or snow at your feet when you sprint and brake
  splats = true,        -- slime, soot and frost stay on the ground for a while
  flashes = true,       -- explosions and shots light up the street
  shake = 1,            -- 0 .. 2     camera kicks
  freeze = true,        -- the short stop in time on huge kills (alone only)
  streaks = true,       -- the show at 5, 10, 25, 50 and 100 kills in a row
  weather = "change",   -- "change" = another one every mission, "off" = the game's own rain, or the name of one mood
  weather_amount = 1,   -- 0 .. 1.5   how much snow, leaves, fog
  life = true,          -- crows, bats, moths, fireflies, steam, flickering lamps
  picture = 1,          -- 0 .. 1     colours, contrast and glow of the whole picture (0 = the game's own)
}
J.set = zcore.save.get("juice", DEFAULT)

-- The settings screen (zcore/settings.lua) shows these; without it they still work from the save file.
local ok, settings = pcall(require, "zcore.settings")
if ok and settings then
  settings.page("juice", {label = "Looks and Effects", order = 20})
  local function entry(key, o)
    o.key, o.default = key, DEFAULT[key]
    o.read = function() return J.set[key] end
    o.write = function(v) J.set[key] = v zcore.save.soon() end
    settings.add("juice", o)
  end
  local function percent(v) return math.floor(v * 100 + .5) .. "%" end
  local moods = {{"change", "Surprise me"}, {"off", "Always rain"}}
  for _, m in ipairs({{"storm", "Thunderstorm"}, {"moon", "Clear night"}, {"fog", "Thick fog"}, {"dusk", "Golden evening"}, {"dawn", "Early morning"}, {"snow", "Snow flurry"}, {"autumn", "Windy autumn"}, {"blood", "Blood moon"}}) do moods[#moods+1] = m end
  entry("weather", {label = "Weather", kind = "choice", choices = moods, detail = "A new forecast for every mission. All of them end with zombies."})
  entry("weather_amount", {label = "Snow, leaves and fog", kind = "slider", min = 0, max = 1.5, step = .25, format = percent, detail = "How much of it flies around your head."})
  entry("picture", {label = "Movie colors", kind = "slider", min = 0, max = 1, step = .1, format = percent, detail = "Colors, contrast and glow. At 0% the picture is just like before."})
  entry("life", {label = "Small animals and lamps", kind = "switch", detail = "Crows, bats, moths, and the lamp nobody ever fixes."})
  entry("particles", {label = "Flying bits", kind = "slider", min = 0, max = 1.5, step = .25, format = percent, detail = "Bones, sparks, smoke, teeth. Turn it down if your computer groans."})
  entry("hits", {label = "Hit effects", kind = "switch", detail = "Every hit shows. The sledgehammer shows it most."})
  entry("deaths", {label = "Fancy deaths", kind = "switch", detail = "Frozen, fried, chopped or blown up: each one looks different."})
  entry("explosions", {label = "Bigger explosions", kind = "switch", detail = "More boom for the same money."})
  entry("coins", {label = "Flying coins", kind = "switch", detail = "Money drops jingle and bounce. The amount stays the same, sadly."})
  entry("dust", {label = "Dust at your feet", kind = "switch", detail = "For everybody who runs away in style."})
  entry("splats", {label = "Stains on the street", kind = "switch", detail = "They fade. The memories do not."})
  entry("flashes", {label = "Flashes of light", kind = "switch", detail = "Turn this off if flashing light bothers you."})
  entry("shake", {label = "Camera kicks", kind = "slider", min = 0, max = 2, step = .25, format = percent, detail = "How hard the camera takes it when something blows up."})
  entry("freeze", {label = "Time stop on huge kills", kind = "switch", detail = "A blink of slow motion when a boss falls. Only when you play alone."})
  entry("streaks", {label = "Kill streak shows", kind = "switch", detail = "Something happens at 5, 10, 25, 50 and 100 kills in a row. It gets worse every time."})
end

local UEHelpers = require("UEHelpers")
function J.host() local g = UEHelpers.GetGameModeBase() return g and g:IsValid() end
-- players(): everybody's body, looked up twice a second. Never keep one of them longer.
local bodies, looked = {}, -1
function J.players()
  local B = zcore.bus
  if B.now - looked > .5 or B.now < looked then
    looked, bodies = B.now, {}
    local s = UEHelpers.GetGameStateBase()
    if s and s:IsValid() then
      for i = 1, #s.PlayerArray do
        local e = s.PlayerArray[i]
        local p = e and e:IsValid() and e.PawnPrivate
        if p and p:IsValid() and p:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then bodies[#bodies+1] = p end
      end
    end
  end
  for i = #bodies, 1, -1 do if not bodies[i]:IsValid() then table.remove(bodies, i) end end
  return bodies
end
-- me(): where our own player stands, once per frame: x, y, z of the FEET (or nil)
local px, py, pz, pf
function J.me()
  local B = zcore.bus
  if pf ~= B.frame then
    pf = B.frame
    local p = UEHelpers.GetPlayer()
    if p and p:IsValid() then local l = p:K2_GetActorLocation() px, py, pz = l.X, l.Y, l.Z - 50 else px = nil end
  end
  return px, py, pz
end
-- cam(): the way the camera looks: yaw, pitch (degrees), once per frame
local cy, cp, cf = 0, -30, nil
function J.cam()
  local B = zcore.bus
  if cf ~= B.frame then
    cf = B.frame
    local c = require("zcore.quick").camera()
    if c then local r = c:GetCameraRotation() cy, cp = r.Yaw, r.Pitch end
  end
  return cy, cp
end
function J.shake(k, secs) k = k * J.set.shake if k > .02 then zcore.camera.shake(k, secs) end end
function J.flash(p, o) if J.set.flashes then zcore.fx.flash(p, o) end end
function J.splat(p, o) if J.set.splats then zcore.fx.splat(p, o) end end
-- where are we: "town", "old" (the game's own map), or the id of a new map
function J.where() if zcore.bus.in_town then return "town" end return zcore.maps.here() end

-- What the weather does to everything else: other parts read this, weather.lua writes it.
J.env = {mood = nil, wet = 1, snow = 0, wind = {60, -40}, grade = {}}

-- Everything we put into the world hangs on one actor, which is gone when the pack stops.
local holder
function J.holder()
  if not (holder and holder:IsValid()) then
    holder = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.CameraActor"), {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0})
  end
  return holder
end
zcore.bus.on("stop", function() if holder and holder:IsValid() then holder:K2_DestroyActor() end holder = nil end)
zcore.bus.on("level", function() holder, bodies, looked, pf, cf = nil, {}, -1, nil, nil end)     -- the old level took them with it

local amount
zcore.bus.on("frame", function()
  local a = math.max(0, math.min(1.5, tonumber(J.set.particles) or 1))
  if a ~= amount then amount = a zcore.fx.amount = a end
end)
zcore.bus.on("stop", function() zcore.fx.amount = 1 end)

for _, f in ipairs({"picture", "weather", "life", "fight", "streaks"}) do
  local fn, err = loadfile(pack.path .. "/" .. f .. ".lua")
  if not fn then error(err) end
  fn(J)
end
