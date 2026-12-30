-- The weather. Every mission on the old map gets another mood: light, fog, what falls from the sky, how wet or white the ground is,
-- and the colours of the picture. New maps bring their own light; they may ask for the falling things of a mood with
--     zcore.maps.define("my_map", {weather = "snow", ...})        (weather = false or nothing: we stay out of it)
-- W.set("snow") changes it at once (tests, the options).
local J = ...
local zcore, bus, fx = J.zcore, J.zcore.bus, J.zcore.fx
local A, UEHelpers = zcore.assets, require("UEHelpers")
local rnd, sin, cos, floor, min, max, abs = math.random, math.sin, math.cos, math.floor, math.min, math.max, math.abs
local W = {}
J.weather = W

-- light: see zcore/maps.lua (M.light). air: what flies about, see AIR below. grade: see picture.lua.
-- ground: road = {shine, brightness}, grass = tint of the lawns. say = what the pilot tells you when you land.
W.MOODS = {
  storm = {name = "Thunderstorm", light = {sun = {color = {.70, .82, 1}, strength = 1.3}, sky = {color = {.58, .70, 1}, strength = 9}, fog = {density = .034}},
    air = {"fogbank"}, wet = 1, wind = {120, -260}, lightning = {5, 13}, leaves = 1.6,
    ground = {road = {.22, .85}, grass = {.80, .88, .90}}, grade = {sat = 1.04, contrast = 1.11, temp = 6100, shadow = {.86, .95, 1.22, 1}, vignette = .85},
    say = {"Thunderstorm", "Metal hats are a bad idea tonight."}},
  moon = {name = "Clear night", light = {sun = {color = {.70, .83, 1}, strength = 5.0, pitch = -46, yaw = -78}, sky = {color = {.60, .73, 1}, strength = 12}, fog = {density = .010}, rain = false},
    air = {"dust"}, wet = 0, wind = {30, -40}, fireflies = 9, bats = 1,
    ground = {road = {.70, 1.45}, grass = {1.10, .98, 1.08}}, grade = {sat = 1.08, contrast = 1.10, temp = 6500, shadow = {.88, .97, 1.20, 1}},
    say = {"Clear night", "Full moon. The zombies are feeling romantic."}},
  fog = {name = "Thick fog", light = {sun = {color = {.85, .95, 1}, strength = .6}, sky = {color = {.74, .86, .92}, strength = 9}, fog = {density = .070, color = {.012, .017, .020}}, rain = false},
    air = {"fogbank", "fogbank2"}, wet = .5, wind = {25, -55}, bats = .5,
    ground = {road = {.34, 1.0}, grass = {.90, .96, .92}}, grade = {sat = .92, contrast = 1.03, temp = 6300, shadow = {.98, 1.04, 1.10, 1}, bloom = 5.4},
    say = {"Thick fog", "If you can read this sign, you are too close."}},
  dusk = {name = "Golden evening", light = {sun = {color = {1, .66, .32}, strength = 13, pitch = -27, yaw = -58}, sky = {color = {.80, .74, .94}, strength = 15}, fog = {density = .016, color = {.022, .010, .006}}, rain = false},
    air = {"dust"}, wet = 0, wind = {70, -110}, leaves = 1, crows = 1.6,
    ground = {road = {.75, 1.12}, grass = {1.12, 1.02, .78}}, grade = {sat = 1.14, contrast = 1.05, temp = 7000, shadow = {.98, .94, 1.16, 1}, light = {1.10, 1.02, .88, 1}, gamma = 1.06},
    say = {"Golden evening", "A lovely night for a walk. A short one."}},
  dawn = {name = "Early morning", light = {sun = {color = {1, .76, .62}, strength = 7, pitch = -22, yaw = 62}, sky = {color = {.80, .80, 1}, strength = 13}, fog = {density = .034, color = {.022, .014, .020}}, rain = false},
    air = {"fogbank", "dust"}, wet = .35, wind = {30, 40}, crows = 1.4, bats = .5,
    ground = {road = {.45, 1.0}, grass = {1.0, 1.06, .96}}, grade = {sat = 1.10, contrast = 1.04, temp = 6350, shadow = {.98, .94, 1.16, 1}, light = {1.08, .99, .98, 1}},
    say = {"Early morning", "Rise and shine. They already did."}},
  snow = {name = "Snow flurry", light = {sun = {color = {.80, .89, 1}, strength = 1.7}, sky = {color = {.80, .90, 1}, strength = 11}, fog = {density = .034, color = {.012, .015, .022}}, rain = false},
    air = {"snow", "snow2"}, wet = 0, snow = 1, wind = {40, -130},
    ground = {road = {.62, 2.2}, grass = {.86, .87, .90}, lawn = "juice_snow.png"}, grade = {sat = .98, contrast = 1.05, temp = 6050, shadow = {.92, .99, 1.18, 1}},
    say = {"Snow flurry", "Frozen food. Still moving."}},
  autumn = {name = "Windy autumn", light = {sun = {color = {1, .74, .44}, strength = 7, pitch = -36, yaw = -70}, sky = {color = {.82, .80, .92}, strength = 12}, fog = {density = .020, color = {.012, .008, .004}}, rain = false},
    air = {"dust"}, wet = .1, wind = {130, -330}, leaves = 5, crows = 1, gusts = 1,
    ground = {road = {.6, 1.0}, grass = {1.45, 1.0, .62}}, grade = {sat = 1.08, contrast = 1.06, temp = 6900, shadow = {.95, .93, 1.08, 1}},
    say = {"Windy autumn", "The leaves are falling. So are the arms."}},
  blood = {name = "Blood moon", light = {sun = {color = {1, .34, .26}, strength = 4.2, pitch = -44, yaw = -80}, sky = {color = {.62, .58, .88}, strength = 10}, fog = {density = .026, color = {.030, .003, .004}}, rain = false},
    air = {"ember", "fogbank_red"}, wet = .3, wind = {25, -35}, bats = 2.2, crows = 1,
    ground = {road = {.45, .9}, grass = {1.05, .86, .84}}, grade = {sat = .98, contrast = 1.12, temp = 6500, shadow = {1.02, .88, 1.08, 1}, vignette = .85},
    say = {"Blood moon", "Nothing to worry about. Probably just paint."}},
}
W.ORDER = {"storm", "moon", "fog", "dusk", "dawn", "snow", "autumn", "blood"} -- for the options

---------------------------------------------------------------- things in the air
-- A field = a few dozen "volumes", each a single model with many flakes in a box, that wander with the wind and come in again on the
-- other side. Moving a volume costs one write, so 600 snow flakes cost as much as 20 particles.
-- n volumes, per = pictures in each, size, box = {deep, wide, high} of one volume, fall = units a second, wind = share of the wind,
-- top/low = where they wander, soft edges, alpha, edge = fades out at the border (for big things that would pop)
W.AIR = {
  snow = {shape = "snow", n = 30, per = 46, size = {3, 7}, box = {800, 900, 700}, fall = {120, 170}, wind = 1, color = {.93, .96, 1}, glow = .8, top = 1000, low = -350, sway = 26, soft = true},
  snow2 = {shape = "flake", n = 7, per = 4, size = {8, 13}, box = {800, 900, 700}, fall = {90, 120}, wind = 1, color = {.95, .98, 1}, glow = .9, top = 1000, low = -350, sway = 34, soft = true},
  dust = {shape = "snow", n = 8, per = 9, size = {2, 3.6}, box = {700, 900, 300}, fall = {-8, 8}, wind = .35, color = {1, .9, .7}, glow = 1.1, alpha = .55, top = 330, low = 60, sway = 18, soft = true, edge = true},
  ember = {shape = "ember", n = 10, per = 7, size = {4, 8}, box = {700, 900, 400}, fall = {-46, -22}, wind = 1, color = {1, .32, .08}, glow = 5, alpha = 1, top = 520, low = -100, sway = 30, soft = true, edge = true},
  fogbank = {shape = "bank", n = 7, per = 1, size = {420, 640}, box = {1, 1, 1}, fall = {0, 0}, wind = 1, color = {.40, .47, .58}, alpha = .13, low = 90, top = 240, sway = 10, soft = true, edge = true, flat = true},
  fogbank2 = {shape = "bank", n = 11, per = 1, size = {380, 700}, box = {1, 1, 1}, fall = {0, 0}, wind = .7, color = {.50, .57, .62}, alpha = .22, low = 60, top = 300, sway = 14, soft = true, edge = true, flat = true},
  fogbank_red = {shape = "bank", n = 7, per = 1, size = {420, 640}, box = {1, 1, 1}, fall = {0, 0}, wind = 1, color = {.42, .10, .11}, alpha = .14, low = 90, top = 220, sway = 10, soft = true, edge = true, flat = true},
}
local BACK, FRONT, SIDE = -900, 2500, 1700                -- the box around the player, turned with the camera: near .. far, left/right
local root, fields, todo = nil, {}, {}
local loc, rot, scl, tint = {X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}, {R=1,G=1,B=1,A=1}
local SCENE = StaticFindObject("/Script/Engine.SceneComponent")
local IDENT = {Rotation = {X=0,Y=0,Z=0,W=1}, Translation = {X=0,Y=0,Z=0}, Scale3D = {X=1,Y=1,Z=1}}
local MAT = {soft = {"/Game/MasterMaterials/M_MYWIDGE.M_MYWIDGE", "SlateUI", FName("TintColorAndOpacity")}, add = {"/Game/MasterMaterials/M_AddGlow.M_AddGlow", "MainShape", FName("Tint")}}
local function color_of(d, a)
  local g = (d.glow or 1) * (d.add and a or 1)
  tint.R, tint.G, tint.B, tint.A = d.color[1] * g, d.color[2] * g, d.color[3] * g, a
  return tint
end
local models = {}
local function model_of(name, d, v)
  local key = name .. v
  if not models[key] then
    local l = {}
    for i = 1, d.per do l[i] = {(rnd() - .5) * d.box[1], (rnd() - .5) * d.box[2], (rnd() - .5) * d.box[3], d.size[1] + rnd() * (d.size[2] - d.size[1]), d.flat and 0 or rnd() * 6.28} end
    models[key] = fx.quads("juice_air_" .. key, l)
  end
  return models[key]
end
local function make_volume(f)                             -- one volume, made in the background
  local d, m = f.d, f.d.soft and MAT.soft or MAT.add
  local h = J.holder()
  if not (root and root:IsValid()) then root = h:AddComponentByClass(SCENE, true, IDENT, false) root:K2_SetWorldLocationAndRotation({X=0,Y=0,Z=0}, {Pitch=0,Yaw=0,Roll=0}, false, {}, false) end
  local mat = A.material(h, nil, m[1])
  mat:SetTextureParameterValue(FName(m[2]), A.texture(fx.art .. "/" .. d.shape .. ".png"))
  if d.soft then mat:SetScalarParameterValue(FName("OpacityFromTexture"), 1) end
  local c = A.build(h, model_of(f.name, d, rnd(d.per > 1 and 3 or 5)), mat)
  c:SetCastShadow(false) c:SetCollisionEnabled(0)
  c.RelativeLocation = {X = 0, Y = 0, Z = -50000}
  c:K2_AttachToComponent(root, FName("None"), 0, 0, 0, false)
  local i = #f + 1
  -- spread evenly: the golden ratio in two directions, the third at random
  f[i] = {c = c, m = mat, u = (i * .618034) % 1 * (FRONT - BACK), v = (i * .754877) % 1 * 2 * SIDE, w = rnd() * (d.top - d.low), fall = d.fall[1] + rnd() * (d.fall[2] - d.fall[1]), t = rnd() * 9, a = -1, fresh = true}
  mat:SetVectorParameterValue(m[3], color_of(d, d.edge and 0 or d.alpha or 1))     -- the soft-edged ones come in from nothing
end
local function clear_air()
  for _, f in ipairs(fields) do for _, e in ipairs(f) do if e.c:IsValid() then e.c:K2_DestroyComponent(e.c) end end end
  fields, todo = {}, {}
end
local air_key
local function set_air(list)                              -- only builds what is new
  local k = max(0, min(1.5, tonumber(J.set.weather_amount) or 1))
  local key = table.concat(list, ",") .. k
  if key == air_key then return end
  air_key = key
  clear_air()
  for _, name in ipairs(list) do
    local d = W.AIR[name]
    local f = {name = name, d = d}
    fields[#fields+1] = f
    for _ = 1, floor(d.n * k + .5) do todo[#todo+1] = f end
  end
end
local last_yaw, last_pitch, nudge, frame = 0, 0, 0, 0
local function step_air(dt)
  if todo[1] then make_volume(table.remove(todo)) end
  if not fields[1] or dt <= 0 then return end
  local x, y, z = J.me()
  if not x then return end
  frame = frame + 1
  local yaw, pitch = J.cam()
  local turned = abs(yaw - last_yaw) + abs(pitch - last_pitch) > .05
  if turned then last_yaw, last_pitch = yaw, pitch end
  local a = math.rad(yaw)
  local ca, sa = cos(a), sin(a)
  local wx, wy = J.env.wind[1], J.env.wind[2]
  local du, dv = wx * ca + wy * sa, -wx * sa + wy * ca    -- the wind as the camera sees it
  local pu, pv = x * ca + y * sa, -x * sa + y * ca
  local LU, LV = FRONT - BACK, 2 * SIDE
  for _, f in ipairs(fields) do
    local d, lh = f.d, f.d.top - f.d.low
    local wind = d.wind * dt
    for i = 1, #f do
      local e = f[i]
      e.t = e.t + dt
      e.u, e.v, e.w = e.u + du * wind, e.v + dv * wind + sin(e.t * .9) * d.sway * dt, e.w - e.fall * dt
      local u, v, w = (e.u - pu) % LU, (e.v - pv) % LV, e.w % lh
      if e.w < 0 or e.w > lh * 4 then e.w = w end
      local fu, fv = u + BACK, v - SIDE
      loc.X, loc.Y, loc.Z = x + fu * ca - fv * sa, y + fu * sa + fv * ca, z + d.low + w
      e.c.RelativeLocation = loc
      if turned or e.fresh then rot.Yaw, rot.Pitch, rot.Roll = yaw + 180, -pitch, 0 e.c.RelativeRotation = rot e.fresh = nil end
      if d.edge and (frame + i) % 4 == 0 then             -- big and glowing things come and go softly at the border
        local q = min(1, u / 500, (LU - u) / 700, v / 450, (LV - v) / 450)
        if d.fall[1] ~= 0 then q = min(q, w / 90, (lh - w) / 90) end
        q = max(0, q) * (d.alpha or 1) * W.fade
        if abs(q - e.a) > .008 then e.a = q e.m:SetVectorParameterValue(d.add and MAT.add[3] or MAT.soft[3], color_of(d, q)) end
      end
    end
  end
  nudge = 1 - nudge
  scl.X = 1 + nudge * 1e-6
  if root and root:IsValid() then root:SetRelativeScale3D(scl) end
end
W.fade = 1

---------------------------------------------------------------- the ground: wet, dry, white
-- All road tiles of one kind share one material, likewise the lawns. We give each kind one copy of its own, once, while you are in
-- town; after that a mood only changes about ten numbers.
local kinds, tiles, queue = {}, {}, nil
local N_ROUGH, N_BRIGHT, N_ADJUST = FName("Roughness"), FName("Brightness"), FName("ColorAdjust")
local N_PIC = FName("Color")
local function kind_of(mat)
  local key = mat:GetAddress()
  local k = kinds[key]
  if k == nil then
    k = false
    local base = mat:GetBaseMaterial()
    local n = base and base:IsValid() and base:GetFName():ToString()
    local what = n == "M_RoadBase" and "road" or n == "M_GrassBase" and "grass"
    if what then
      local m = A.material(J.holder(), nil, mat:GetFullName():match("%S+$"))
      local v = m:K2_GetVectorParameterValue(N_ADJUST)
      k = {m = m, what = what, old = mat, rough = m:K2_GetScalarParameterValue(N_ROUGH), bright = m:K2_GetScalarParameterValue(N_BRIGHT), adjust = {v.R, v.G, v.B}, pic = what == "grass" and m:K2_GetTextureParameterValue(N_PIC) or nil}
      if mat:GetFName():ToString() == "MI_ParkGravel" then k.what = "gravel" end
    end
    kinds[key] = k
  end
  return k or nil
end
local function collect()                                  -- 40 tiles a frame
  if not queue then
    queue = {}
    for _, a in ipairs(FindAllOf("StaticMeshActor") or {}) do queue[#queue+1] = a end
  end
  for _ = 1, 40 do
    local a = table.remove(queue)
    if not a then break end
    if a:IsValid() then
      local c = a.StaticMeshComponent
      if c and c:IsValid() then for i = 0, min(4, c:GetNumMaterials()) - 1 do
        local m = c:GetMaterial(i)
        local k = m and m:IsValid() and kind_of(m)
        if k then c:SetMaterial(i, k.m) tiles[#tiles+1] = {c, i, k.old} end
      end end
    end
  end
  if #queue == 0 then W.ground_ready = true end
end
local ground_now
local function set_ground(g)
  ground_now = g
  if not W.ground_ready then return end
  g = g or {}
  local r, t = g.road, g.grass or {1, 1, 1}
  for _, k in pairs(kinds) do if k and k.m:IsValid() then
    if k.what == "road" then k.m:SetScalarParameterValue(N_ROUGH, r and r[1] or k.rough) k.m:SetScalarParameterValue(N_BRIGHT, k.bright * (r and r[2] or 1))
    elseif k.what == "grass" then k.m:SetVectorParameterValue(N_ADJUST, {R = k.adjust[1] * t[1], G = k.adjust[2] * t[2], B = k.adjust[3] * t[3], A = 0})
      local pic = g.lawn and A.texture(J.pack.art(g.lawn)) or k.pic
      if pic and pic:IsValid() and k.shows ~= (g.lawn or "") then k.shows = g.lawn or "" k.m:SetTextureParameterValue(N_PIC, pic) end
    end
  end end
end
W.kinds = function() return kinds, #tiles end
local function put_ground_back()
  for _, t in ipairs(tiles) do if t[1]:IsValid() and t[3]:IsValid() then t[1]:SetMaterial(t[2], t[3]) end end
  kinds, tiles, queue, W.ground_ready = {}, {}, nil, nil
end

---------------------------------------------------------------- lightning
local atmos, next_bolt, afterglow = nil, 6, 0
local function atmosphere() if not (atmos and atmos:IsValid()) then atmos = FindFirstOf("BP_Atmospherics_C") end return atmos and atmos:IsValid() and atmos or nil end
function W.strike(at)                                     -- a bolt from the top of the picture into the street
  local x, y, z = J.me()
  if not x then return end
  local yaw, pitch = J.cam()
  yaw = math.rad(yaw)
  local up = max(.3, cos(math.rad(pitch or -50)))         -- the picture faces the camera: this puts its foot on the ground
  local side, deep = (rnd() < .5 and -1 or 1) * (280 + rnd() * 420), -60 + rnd() * 480 -- beside the player, always in the picture
  at = at or {X = x + deep * cos(yaw) - side * sin(yaw), Y = y + deep * sin(yaw) + side * cos(yaw), Z = z}
  for i = 0, 1 do fx.burst(at, {shape = "strike", soft = true, color = i == 0 and {1, 1, 1} or {.50, .72, 1}, glow = 2.6 - i * 1.2, alpha = 1 - i * .4, size = 820, lift = 410 / up, count = 1, speed = 0, gravity = 0, spin = 0, life = .24 + i * .16, fade = true, exact = true}) end
  J.flash(at, {color = {.62, .80, 1}, power = 5, reach = 2600, seconds = .45, up = 260})
  fx.burst(at, {preset = "sparks", count = 16, clump = 4, colors = {{.6, .8, 1}, {1, 1, 1}}})
  fx.burst(at, {shape = "shock", ground = true, soft = true, color = {.5, .75, 1}, glow = 2, alpha = .7, size = 160, grow = 4, count = 1, speed = 0, gravity = 0, spin = 0, life = .4, fade = true, lift = 8})
  fx.burst(at, {shape = "cloud", soft = true, color = {.20, .22, .26}, alpha = .5, count = 6, clump = 3, size = {90, 140}, speed = {20, 60}, gravity = -70, life = {1.2, 2}, grow = .8, fade = true})
  J.splat(at, {shape = "scorch", color = {.02, .02, .03}, size = 190, life = 14, wet = .1})
  J.picture.kick{light = {1.5, 1.6, 1.9, 1}, sat = .75, seconds = .4}
  J.shake(.8, .45)
  afterglow = .5
end
local function step_lightning(dt, mood)
  local a = atmosphere()
  if not a then return end
  if not mood.lightning then
    if mood.light and mood.light.rain == false and a.TimeUntilLightning < 5 then a.TimeUntilLightning = 60 end -- no rain, no thunder
    return
  end
  next_bolt = next_bolt - dt
  if next_bolt > 0 then return end
  local l = mood.lightning
  next_bolt = l[1] + rnd() * (l[2] - l[1])
  a.TimeUntilLightning = 0                                -- the game's own sheet lightning and thunder
  if rnd() < .55 then W.strike() end
end

---------------------------------------------------------------- choosing and changing
local rain_sound
local function hush(quiet)                                -- the sound of rain belongs to the rain
  local a = atmosphere()
  local r = a and a.rainloop
  if not (r and r:IsValid()) then return end
  rain_sound = rain_sound or r.VolumeMultiplier
  r:SetVolumeMultiplier(quiet and .01 or rain_sound)
end
function W.pick()
  local mine = zcore.save.get("juice_weather", {last = "", before = ""})
  local l = {}
  for _, n in ipairs(W.ORDER) do if n ~= mine.last and n ~= mine.before then l[#l+1] = n end end
  local n = l[rnd(#l)]
  mine.before, mine.last = mine.last, n
  zcore.save.soon()
  return n
end
-- set(name): now. set(nil): back to the game's own.
function W.set(name)
  local m = name and (W.MOODS[name] or error("no weather called " .. tostring(name)))
  local e = J.env
  local own_light = J.where() ~= "old" and J.where() ~= "town"
  if not own_light then
    if m then zcore.maps.light(m.light) W.lit = true elseif W.lit then zcore.maps.light(nil) W.lit = nil end
    hush(m and m.light.rain == false or false)
    set_ground(m and m.ground)
  end
  e.mood, e.name, e.wet, e.snow = m, name, m and m.wet or 1, m and m.snow or 0
  e.wind, e.grade = m and m.wind or {60, -40}, m and not own_light and m.grade or {}
  set_air(m and m.air or {})
  next_bolt = 4 + rnd() * 4
  W.now = name
end
local wanted_before
local function wanted()                                   -- what the settings and the place ask for right now
  if J.where() == "town" then return nil end
  if J.where() ~= "old" then
    local live = zcore.maps.live
    local w = live and live.def.weather
    return w and W.MOODS[w] and w or nil
  end
  local s = J.set.weather
  if s == "off" then return nil end
  if W.MOODS[s] then return s end
  W.today = W.today or W.pick()
  return W.today
end
-- The light may only change while the screen is dark, so we look at the game's phase often: it turns to 1 before the picture comes back.
local t, phase, announced = 0, nil, nil
bus.on("frame", function(dt)
  t = t + dt
  if t < .15 or not bus.ready then return end
  t = 0
  local g = UEHelpers.GetGameModeBase()
  local host = g and g:IsValid()
  local now = host and g.CurrentGamePhase or (bus.in_town and 0 or 1)
  if now == 0 and phase == 1 and not bus.in_town then return end -- just died: the weather stays until you wake up in town
  if now ~= phase then
    phase = now
    if now == 0 then W.today, announced = nil, nil end
  end
  local want
  if now == 0 then want = nil else want = wanted() end
  if want ~= W.now then
    if not W.checked then W.checked = true zcore.maps.light(nil) end -- lets the library remember the game's own light first
    W.set(want)
  end
end)
bus.on("mission", function()
  bus.after(2.5, function()
    local m = J.env.mood
    if m and not announced and J.where() == "old" and J.set.weather == "change" then announced = true zcore.ui.toast(m.say[1], m.say[2], {seconds = 4}) end
  end)
end)
bus.on("tick", function(dt)
  if not W.ground_ready and J.set.weather ~= "off" and bus.ready and dt > 0 then
    collect()
    if W.ground_ready and ground_now then set_ground(ground_now) end
  end
  if air_key and J.env.mood then set_air(J.env.mood.air) end -- the amount may have been changed
  step_air(dt)
  if dt > 0 and J.env.mood and J.where() == "old" and not bus.in_town then step_lightning(dt, J.env.mood) end
end, "juice", true)
bus.on("level", function() fields, todo, root, air_key, atmos, kinds, tiles, queue, W.ground_ready, W.now, W.lit, W.checked = {}, {}, nil, nil, nil, {}, {}, nil, nil, nil, nil, nil end)
bus.on("stop", function()
  if W.lit then pcall(zcore.maps.light, nil) end
  hush(false) clear_air() put_ground_back()
end)
