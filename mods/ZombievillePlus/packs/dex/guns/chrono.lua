-- Reverse-Tuesday Chrono Rifle: what it hits moonwalks back to where it was four seconds ago, on a clock running backwards.
-- Also it is a toaster: every shot pops out a slice.
local zcore, pack, D = ...
local gear, bus, fx, ui = zcore.gear, zcore.bus, zcore.fx, zcore.ui
local sqrt, atan, deg, min, max, floor, rnd = math.sqrt, math.atan, math.deg, math.min, math.max, math.floor, math.random
local PURPLE, GOLD = {.55, .3, 1}, {1, .82, .4}
local BACK, STEP, TAKE, FAR, MOST = 4, .2, 1.3, 520, 8       -- seconds rewound, between two notes of where everyone is, the trip, the least it goes, how many

local function quad(name)                                     -- a flat card on the ground, 100 wide
  local m = {name = name, v = {}, n = {}, uv = {}, t = {0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2}}
  for i, c in ipairs({{50, -50}, {50, 50}, {-50, 50}, {-50, -50}}) do
    m.v[i] = {X = c[1], Y = c[2], Z = 0} m.n[i] = {X = 0, Y = 0, Z = 1} m.uv[i] = {X = (i == 1 or i == 4) and 0 or 1, Y = i < 3 and 0 or 1}
  end
  return m
end
local CLOCK, FACE = quad("dex_chrono_clock"), pack.art("models/dex_pause_dial.png")

-- where everyone has been: only written while somebody holds the rifle
local past = setmetatable({}, {__mode = "k"})
local function held() for _, r in pairs(D.live) do if r.def.id == "chrono" then return true end end end
local memory = bus.every(STEP, function()
  if not bus.in_mission or not held() then return end
  for _, e in ipairs(gear.crowd()) do
    local l = past[e]
    if not l or bus.now - l[#l].t > STEP * 3 then l = {} past[e] = l end           -- a pooled zombie that came back is a new one
    l[#l+1] = {t = bus.now, x = e.x, y = e.y}
    if #l > floor(BACK / STEP) + 1 then table.remove(l, 1) end
  end
end)
memory.stays = true      -- or a level change after loading takes it away (see core.lua)

-- the way back: where it came from, and on past that if it had not come far enough to be worth seeing
local function way(s, e)
  local l, path = past[e], {}
  if l then for i = #l, 1, -3 do path[#path+1] = l[i] end if l[1] ~= path[#path] then path[#path+1] = l[1] end end
  local long, x, y = 0, e.x, e.y
  for _, q in ipairs(path) do long = long + sqrt((q.x - x) ^ 2 + (q.y - y) ^ 2) x, y = q.x, q.y end
  if long < FAR then
    local dx, dy = x - s.at.X, y - s.at.Y
    local d = max(1, sqrt(dx * dx + dy * dy))
    path[#path+1] = {x = x + dx / d * (FAR - long), y = y + dy / d * (FAR - long)}
    long = FAR
  end
  return path, long
end

local function rewind(s, e)
  local path, long = way(s, e)
  local i, mark, speed = 1, 0, min(900, long / TAKE)
  return gear.hold(e, TAKE, function(_, h, dt)
    local q = path[i]
    local dx, dy = q.x - e.x, q.y - e.y
    local d = sqrt(dx * dx + dy * dy)
    if d < 40 and i < #path then i = i + 1 end
    if d < 25 then h.vx, h.vy = 0, 0
    else
      h.vx, h.vy = dx / d * speed, dy / d * speed
      h.yaw = deg(atan(-dy, -dx))                              -- facing the way it came: a moonwalk
    end
    mark = mark - dt
    if mark <= 0 then
      mark = .2
      fx.burst({X = e.x, Y = e.y, Z = s.floor + 60}, {shape = "ghost", soft = true, color = PURPLE, glow = 2, count = 1, size = 70, speed = 0, gravity = 0, spin = 0, life = .45, fade = true, rank = .6})
    end
  end)
end

D.gun("chrono", {
  name = "Chrono Rifle", title = "Reverse-Tuesday Chrono Rifle", price = 30000, ammo = 12, rate = 1.2, base = "EnergyRifle",
  model = "dex_chrono", icon = "dex_chrono", color = PURPLE,
  pitch = "Built by a watchmaker who ain't been born yet. Rewinds a man four whole seconds. Also it's a toaster.",
  does = "Zombies it hits moonwalk back to where they were four seconds ago.",
  facts = {{"Rewinds", "4 seconds"}, {"Toast", "Medium"}},
  fire = function(run, s)
    local clocks = {}
    for _, e in ipairs(D.lane(s, 1000, 220)) do
      run.hit(e, .5, {})
      if gear.alive(e) and rewind(s, e) then
        local c = run.prop(CLOCK, {at = {X = e.x, Y = e.y, Z = s.floor + 8 + #clocks}, picture = FACE, tint = {1.7, 1.25, .45, .9}, shadow = false, scale = .1})
        clocks[#clocks+1] = {e = e, p = c}
      end
      fx.burst({X = e.x, Y = e.y, Z = e.h}, {shape = "gear", soft = true, color = GOLD, glow = 3, count = 5, size = {24, 40}, speed = {140, 340}, gravity = 0, drag = 3, spin = {-500, 500}, life = {.6, .9}})
      if #clocks >= MOST then break end
    end
    if #clocks > 0 then ui.pop({X = clocks[1].e.x, Y = clocks[1].e.y, Z = clocks[1].e.h + 140}, "<< REWIND", {color = {.8, .65, 1}, size = 52, seconds = 1.2, up = 40, key = "dex_rewind"}) end
    D.sound("Money/Money_Small_Meta", s.at, .7, .55)
    -- the toaster: out it pops, over the shoulder, and down with a ding
    local toast = run.prop("dex_chrono_toast", {at = s.from, scale = 1.5})
    local side = rnd() < .5 and -1 or 1
    local x, y, z, up, down = s.at.X, s.at.Y, s.at.Z + 90, 620, false
    run.tick = function(dt)
      local k = min(1, run.t / .25)
      for _, c in ipairs(clocks) do
        if c.p.ok() then
          c.p.x, c.p.y = c.e.x, c.e.y
          c.p.s = 1.8 * k * min(1, max(0, (TAKE + .25 - run.t) * 5))
          c.p.yaw = -run.t * 620                                -- hands going the wrong way, fast
        end
      end
      if not down then
        up = up - 1500 * dt
        x, y, z = x - s.dir.Y * side * 150 * dt, y + s.dir.X * side * 150 * dt, z + up * dt
        if z <= s.floor + 24 and up < 0 then
          z, down = s.floor + 24, true
          ui.pop({X = x, Y = y, Z = z + 60}, "DING!", {color = {1, .9, .5}, size = 34, seconds = .8, up = 60})
          D.sound("CoinPickup/CoinPickup_Meta", {X = x, Y = y, Z = z}, .9, 2)
        end
        toast.x, toast.y, toast.z, toast.roll, toast.yaw = x, y, z, run.t * 540 * side, s.yaw
      else toast.x, toast.y, toast.z, toast.roll = x, y, z, 0 end
      if run.t > TAKE + .6 then run.over() end
    end
  end,
})
