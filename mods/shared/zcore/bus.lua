-- zcore.bus: events and timers. One loop drives everything, once per rendered frame.
--   bus.on("kill", function(rec, style) ... end [, owner])  -> handle; handle.off() stops it
--   bus.emit("my_event", ...)
--   bus.after(2.5, fn)   bus.every(1, fn)  -> handle; handle.off() cancels. fn returning false stops an every().
-- Times are GAME seconds: they stop while the game is paused.
-- Events sent by the library:
--   tick(dt)            every frame while a level is running; dt is 0 while paused
--   frame(dt)           every frame in real seconds, also while paused (menus, camera)
--   level()        a level was (re)loaded: old objects are gone
--   ready()             zombies and corpses exist now (in town, or straight away when loaded during a mission)
--   town()              the player is in town (also back from a mission; the level stays loaded, so what you built is still there)
--   mission()           fighting has started                        mission_end(died)
--   difficulty(n)       the threat level changed (1 = one skull)     player_died()
--   from zcore.zombies: spawn(rec) hit(rec) attack(rec) bite(rec, damage) kill(rec, style)
-- CO-OP: only the host's game decides what happens in the world. When this player is a GUEST in somebody else's game, bus.guest is true
-- and mission, mission_end and difficulty are never sent, so packs that wait for them stay quiet. The guest still gets level, ready,
-- town (while near the helicopter circle), player_died, tick and frame: camera, settings and the stands in town work there too.
-- A guest with this mod also gets the host's map (zcore.maps, zcore.coop). Everything else a pack makes is seen only on the machine that made it.
-- Timers (every, after) end when a level loads, except those made while a pack loads. Others that should go on belong into on("tick") or are
-- started again in on("town") / on("mission").
-- bus.host() says whether we may change the world (spawn, kill, move things). bus.alone() is true when no second player is in the game.
-- A handler that throws is reported once, and switched off after 25 errors, so one bad pack cannot break the rest.
local B = {now = 0, frame = 0, errors = {}, in_mission = false, in_town = false}
local UEHelpers = require("UEHelpers")
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local handlers, timers = {}, {}
local MAX_ERRORS = 25

function B.log(s) print("[zcore] " .. tostring(s) .. "\n") end
-- guard: run fn safely. `h` (optional table) remembers its error count and is switched off when it keeps failing.
local function trace(e) return debug.traceback(tostring(e), 2) end
local function after(h, what, ok, ...)       -- no tables made here: this runs some hundred times a frame
  if ok then return ... end
  local msg = tostring((...))
  local first = msg:match("^[^\n]*")
  local key = (h and h.owner or "?") .. " " .. what .. ": " .. first
  if not B.errors[key] then B.errors[key] = 0 B.log("ERROR in " .. key .. "\n" .. msg) end
  B.errors[key] = B.errors[key] + 1
  if h then
    h.bad = (h.bad or 0) + 1
    if h.bad >= MAX_ERRORS and not h.dead then h.dead = true B.log("switched off after " .. MAX_ERRORS .. " errors: " .. key) end
  end
end
function B.guard(h, what, fn, ...) return after(h, what, xpcall(fn, trace, ...)) end

B.owner = nil -- set by the pack loader, so errors name the pack
local halves = 0
function B.on(event, fn, owner, half)
  assert(type(fn) == "function", "bus.on(event, function)")
  local h = {fn = fn, owner = owner or B.owner or "core"}
  h.off = function() h.dead = true end
  if half then                                                  -- on("tick", fn, owner, true): decoration. Every second frame is enough while frames are short
    halves = halves + 1
    local odd, owed = halves % 2, 0
    h.fn = function(dt)
      owed = owed + dt
      if dt > 0 and dt < 1 / 58 and B.frame % 2 ~= odd then return end
      local t = owed owed = 0
      return fn(t)
    end
  end
  handlers[event] = handlers[event] or {}
  table.insert(handlers[event], h)
  return h
end
function B.emit(event, ...)
  local l = handlers[event]
  if not l then return end
  local dead = false
  for i = 1, #l do
    local h = l[i]
    if h.dead then dead = true else B.guard(h, event, h.fn, ...) end
  end
  if dead then for i = #l, 1, -1 do if l[i].dead then table.remove(l, i) end end end
end

local function timer(s, fn, again)
  assert(type(s) == "number" and type(fn) == "function", "timer(seconds, function)")
  local h = {at = B.now + s, fn = fn, again = again and math.max(s, 0) or nil, owner = B.owner or "core"}
  h.off = function() h.dead = true end
  -- Made while the packs were loading: nobody would ever start it again, so it outlives levels. In a real start the game is already
  -- running by then and may have seen a level, so the pack loader says so itself (B.loading).
  h.stays = (B.loading or not B.level_seen) or nil
  timers[#timers+1] = h
  return h
end
function B.after(s, fn) return timer(s, fn, false) end
function B.every(s, fn) return timer(s, fn, true) end

---------------------------------------------------------------- what is going on in the game
local world_key, last_diff, was_dead, probe
local function pools_ready(g)
  for _, k in ipairs({"BasicZombies", "FastZombies", "SlowZombies", "SpitterZombies", "BoomerZombies"}) do
    local p = g[k]
    if not p:IsValid() or #p.PoolArray == 0 then return false end
  end
  return true
end
local circle
local function level_over()                         -- timers belong to the level they were made in
  local keep = {}
  for _, h in ipairs(timers) do if h.stays and not h.dead then keep[#keep+1] = h end end
  timers = keep
end
local function guest(p)                        -- in somebody else's game: there is no game mode on this machine
  local w = UEHelpers.GetWorld()
  if not (w and w:IsValid()) or p:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return false end
  local key = w:GetAddress()
  if key ~= world_key then
    world_key, B.guest, B.in_town, B.in_mission, last_diff, was_dead, circle = key, true, false, false, nil, false, nil
    if B.level_seen then level_over() end
    B.level_seen, B.ready = true, false
    B.log("guest in somebody else's game: only camera, settings and shops are on")
    B.emit("level")
    B.ready = true
    B.emit("ready")
  end
  if not (circle and circle:IsValid()) then circle = FindFirstOf("BP_MissionStartCircle_C") end
  if circle and circle:IsValid() then
    local near = not p.IsDead and p:GetDistanceTo(circle) < 3500
    if near and not B.in_town then B.in_town = true B.emit("town") elseif not near then B.in_town = false end
  end
  if p.IsDead ~= was_dead then was_dead = p.IsDead if was_dead then B.emit("player_died") end end
  return true
end
function B.host() return UEHelpers.GetGameModeBase():IsValid() end
function B.alone()                             -- nobody else is in this game (only then may a menu stop the time)
  local s = UEHelpers.GetGameStateBase()
  return B.host() and (not (s and s:IsValid()) or #s.PlayerArray < 2)
end
local function watch(p)
  local g = UEHelpers.GetGameModeBase()
  if not g:IsValid() then return guest(p) end
  B.guest = false
  local key = g:GetAddress()
  if key ~= world_key then
    world_key, B.in_town, B.in_mission, last_diff, was_dead = key, false, false, nil, false
    if B.level_seen then level_over() end
    B.level_seen, B.ready = true, false
    B.emit("level")
  end
  if p:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return true end
  if not B.ready and pools_ready(g) then B.ready = true B.emit("ready") end
  if not B.ready then return true end
  local phase = g.CurrentGamePhase
  if phase == 0 then
    if B.in_mission then B.in_mission = false B.emit("mission_end", p.IsDead) end
    if not B.in_town and not p.IsDead then B.in_town = true B.emit("town") end -- after dying it takes ~10 s to get home; the level is never reloaded
  elseif phase == 1 then
    B.in_town = false
    if not B.in_mission and g.SpawningEnabled then B.in_mission = true B.emit("mission") end
    if B.in_mission and g.DifficultyLevel ~= last_diff then last_diff = g.DifficultyLevel B.emit("difficulty", last_diff) end
  end
  local dead = p.IsDead and not (B.hold_death and B.hold_death(p))  -- a pack may say this is not a death yet (couch: a downed player)
  if dead ~= was_dead then was_dead = dead if was_dead then B.emit("player_died") end end
  return true
end

function B.step(dt)
  B.now, B.frame = B.now + dt, B.frame + 1
  local due = timers
  for i = 1, #due do
    local h = due[i]
    if not h.dead and B.now >= h.at then
      local r = B.guard(h, "timer", h.fn)
      if h.again and r ~= false then h.at = math.max(h.at + h.again, B.now) else h.dead = true end
    end
  end
  if timers == due then for i = #due, 1, -1 do if due[i].dead then table.remove(due, i) end end end
  B.emit("tick", dt)
end

local seen_body, seen_clock = nil, 0
function B.start()
  if B.loop then return end
  B.loop = LoopInGameThreadAfterFrames(1, function()
    B.guard(nil, "main loop", function()
      local p = UEHelpers.GetPlayer()
      if not (p and p:IsValid()) then return end
      -- A new level must be noticed BEFORE anything runs on it: whatever is left from the old one is freed memory, and touching it ends
      -- the game. A level's clock starts again from zero, and it gives the player a new body; either one means "look right now".
      local body, clock = p:GetAddress(), GS:GetTimeSeconds(p)
      local again = clock < seen_clock
      if again then world_key = nil end                 -- the new game mode may sit where the old one did
      if again or body ~= seen_body or B.frame % 6 == 0 or not probe then probe = watch(p) end
      seen_body, seen_clock = body, clock
      local t = os.clock()
      B.emit("frame", math.min(.1, t - (B.clock or t)))
      B.clock = t
      B.step(GS:GetWorldDeltaSeconds(p))
    end)
  end)
end
function B.stop()
  if B.loop then CancelDelayedAction(B.loop) B.loop = nil end
  B.emit("stop")
  handlers, timers = {}, {}
end
return B
