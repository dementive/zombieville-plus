-- Pack play: the two things that go by a real sprint, Linebacker and Zoomy Juice, on the pretend gamepad (right shoulder = sprint).
--   python tools/ztest.py run tests/packs/play_mutation_sprint.lua --mode hidden --start mission --timeout 300
dofile(ZMOD .. "/tests/pad.lua")
local P, M
local top, watch = 0, nil
local function alive() local l = {} for _, z in ipairs(FindAllOf("ZombieCharacter") or {}) do if z.ZombieState == 2 then l[#l+1] = z end end return l end
local function health() local h = 0 for _, z in ipairs(alive()) do h = h + z.ZcoreHealth end return h end
local function put(d, turned)
  local p = player()
  local l, yaw = p:K2_GetActorLocation(), math.rad(p:K2_GetActorRotation().Yaw + turned)
  zombies.spawn("s5", {X = l.X + math.cos(yaw) * d, Y = l.Y + math.sin(yaw) * d, Z = l.Z}, {level = 3})
end
local function go(ly, sprint)                   -- push the stick for a while and note the top speed
  step(function()
    top = 0
    watch = bus.on("tick", function() local v = player():GetVelocity() top = math.max(top, math.sqrt(v.X ^ 2 + v.Y ^ 2)) end)
    PAD.set{ly = ly, buttons = sprint and {"RB"} or {}}
  end)
  wait(1.2)
  step(function() watch.off() PAD.set{ly = 0, buttons = {}} end)
  wait(3.5)                                     -- catch your breath
end

step(function()
  zc_load({"play"}) P = zcore.packs.loaded.play.api M = P.mutations
  P.powers.chance, P.powers.soda_chance, P.powers.flavor_chance = 0, 0, 0
  P.save.mode, P.save.way, P.save.start = "mutation", "stay", "own"
  zombies.define("s5", {base = "Basic", chance = 0}) zc_guns(false)
end)
wait_for(function() return mission_ready() end, 60, "mission")
step(function() god(true) zc_quiet(true) zombies.natural = false M.next = 1e9 end)
wait(4)
step(function() PAD.set{buttons = {}, lx = 0, ly = 0} end)          -- plug it in: the game takes a moment to notice a pad
wait(2)
step(function() PAD.set{ly = 1} end)
wait_for(function() local v = player():GetVelocity() return v.X * v.X + v.Y * v.Y > 100 * 100 end, 60, "the pad is noticed")
step(function() PAD.set{ly = 0} end)
wait(1)

local plain, zoomy
go(1, true)
step(function() plain = top check(plain > 340, "a sprint is faster than a walk", math.floor(plain)) end)
step(function() P.sodas.give(player(), "zoomy") end)
go(-1, true)
step(function() zoomy = top check(math.abs(zoomy / plain - 1.2) < .08, "Zoomy Juice: a fifth faster", math.floor(plain) .. " then " .. math.floor(zoomy)) end)

local before
step(function() M.give("tackle") M.give("tackle") M.give("tackle") for i = 0, 5 do put(420, i * 60) end end)
wait_for(function() return #alive() > 0 end, 20, "one has climbed out")
step(function() before = health() PAD.set{ly = 0} end)
wait(1)
go(1, false)
step(function() equal(math.floor(health()), math.floor(before), "walking past them does nothing") before = health() end)
for _, ly in ipairs({1, -1, 1}) do go(ly, true) end
step(function()
  check(health() < before, "a sprint into them hurts", math.floor(health()) .. " of " .. math.floor(before))
  check(#bus.errors == 0, "no errors", bus.errors[1])
  PAD.set{buttons = {}}
end)
