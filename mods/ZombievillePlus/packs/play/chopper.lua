-- Last Chopper Out. After a few minutes a ring appears: stand in it to call the chopper, hold out while it comes, climb on, and leave with a bonus.
--   The game only ends a mission when everyone dies. So leaving IS the game's own death (SR_Die), with its timer run eight times as fast
--   behind a black screen: the game ends the mission, takes everybody home and keeps their money. Nobody sees or hears a death.
local P = ...
local zcore = P.zcore
local UEHelpers = require("UEHelpers")
local bus, ui, missions, money = zcore.bus, zcore.ui, zcore.missions, zcore.money

-- call/board = seconds in the ring; hold = seconds until the chopper is there; share = of the cash picked up this mission; per_level = per threat level
local C = {call = 2, hold = 30, board = 1.2, radius = 190, share = .5, per_level = 250, minutes = nil}
P.chopper = C
local S                                        -- the run of this mission, nil = no chopper
function C.state() return S end

local MESH = "/Game/Vehicles/Helicopter/Helicopter_DropoffWithLadder"   -- the one that drops you off: already in the game, ladder and all
local ARRIVE = 6                               -- seconds of the flight in
local LEAVE, BLACK = 3.6, .7                   -- seconds of the flight out, of the fade

local function everyone()                     -- also those who are down or dying: danger.players() leaves them out
  local out = {}
  for _, p in ipairs(FindAllOf("BP_PlayerCharacter_C") or {}) do if p:IsValid() and p.Controller:IsValid() then out[#out+1] = p end end
  return out
end
local function living()
  local out = {}
  for _, p in ipairs(zcore.danger.players()) do if not p.IsDead then out[#out+1] = p end end
  return out
end
local function inside(p, at) local l = p:K2_GetActorLocation() return (l.X - at.X) ^ 2 + (l.Y - at.Y) ^ 2 < C.radius ^ 2 end

---------------------------------------------------------------- the chopper itself
-- Its one animation IS the drop-off: it hangs at ladder height for the first second and then climbs out of sight. So the pose is set by hand:
-- backwards to fly in, round and round the first moments to hover, forwards to leave.
local FAR, THERE, HOVER0, HOVER1 = 4, .4, .05, .75        -- seconds into the animation
local LADDER = 36                                          -- the ladder hangs this far off the actor's middle
local function chopper(at)
  local mesh, anim = StaticFindObject(MESH .. ".Helicopter_DropoffWithLadder"), StaticFindObject(MESH .. "_Anim.Helicopter_DropoffWithLadder_Anim")
  if not (mesh and mesh:IsValid() and anim and anim:IsValid()) then bus.log("play: no helicopter model") return nil end
  local a = UEHelpers.GetWorld():SpawnActor(StaticFindObject("/Script/Engine.SkeletalMeshActor"), {X = at.X, Y = at.Y - LADDER, Z = at.Z}, {Pitch = 0, Yaw = 90, Roll = 0})
  local c = a.SkeletalMeshComponent
  c:SetMobility(2)
  c.BoundsScale = 30                            -- it flies far from the actor: do not let the game think it is out of view
  c:SetSkeletalMeshAsset(mesh)
  c:PlayAnimation(anim, false)
  c:SetPlayRate(0)
  c:SetPosition(FAR, false)
  a:SetActorEnableCollision(false)
  return {actor = a, c = c, t = FAR, clock = 0}
end
local function pose(h, t) h.t = t h.c:SetPosition(t, false) end

---------------------------------------------------------------- the black screen
local veil
local function cover(alpha, big, small)
  if alpha <= 0 then if veil then for _, part in ipairs(veil) do part.remove() end veil = nil end return end
  if not veil then                             -- each part pinned to the middle of the screen (a pinned group shows nothing)
    veil = {ui.box(nil, {anchor = "center", x = 0, y = 0, w = 4800, h = 2800, color = {0, 0, 0}, radius = 0}),
      ui.text(nil, "", {anchor = "center", x = 0, y = -80, size = 110, color = ui.GREEN, align = "center", font = "bold"}),
      ui.text(nil, "", {anchor = "center", x = 0, y = 50, size = 40, color = ui.WHITE, align = "center"})}
  end
  for _, part in ipairs(veil) do part.alpha(math.min(1, alpha)) end
  if big then veil[2].set(big) veil[3].set(small or "") end
end

---------------------------------------------------------------- the run
local function clear_marks() missions.mark("play_evac", nil) missions.point("play_evac", nil) end
local function drop()                          -- the chopper is not wanted any more
  if not S then return end
  clear_marks()
  if S.heli and S.heli.actor:IsValid() then S.heli.actor:K2_DestroyActor() end
  cover(0)
  S, C.escaping = nil, false
end

local function offer()
  local at = missions.spot{min = 700, max = 1400, clear = 160}
  S.phase, S.at, S.held = "ready", at, 0
  missions.mark("play_evac", at, C.radius)
  missions.point("play_evac", at)
  ui.banner("EVAC IS READY", "Stand in the ring to call the chopper. Or stay and get rich.", {seconds = 3.2, color = ui.GREEN})
  missions.sound("Buzzer/Buzzer_Meta")
end
local function call()
  S.phase, S.left, S.wave, S.beep = "called", C.hold, 1, 5
  missions.point("play_evac", nil)
  ui.banner("HOLD THE RING", "They heard the chopper too.", {seconds = 2.4, color = ui.RED})
  missions.sound("Helicopter/HelicopterTakeoff_Meta")
end
local function arrived()
  S.phase, S.held = "boarding", 0
  missions.point("play_evac", S.at)
  ui.banner("GET ON", "Stand under the ladder.", {seconds = 2, color = ui.GREEN})
end
local ride                                      -- (below, with the flying)
local function leave(players)
  S.phase, S.t, S.riders = "leaving", 0, players
  C.escaping = true                            -- from here on nothing that happens to them is a death
  clear_marks()
  zcore.danger.grace(20)
  for i, p in ipairs(players) do
    p.allInputLocked, p.firingLocked, p.ValidZombieTarget = true, true, false
    p.CharacterMovement:DisableMovement()
    if i > 1 then p:SetActorHiddenInGame(true) end
  end
  ride()
  missions.sound("Applause/NewRecord_Meta")
end
local function vanish()                        -- the screen is black: the game's own way home
  S.phase, S.t = "gone", 0
  local earned = math.max(0, P.earned())
  local g = UEHelpers.GetGameModeBase()
  S.pay = math.floor(earned * C.share + C.per_level * math.max(1, g.DifficultyLevel))
  cover(1, "ESCAPED!", "Threat level " .. g.DifficultyLevel .. ".  Bonus " .. money.text(S.pay))
  if S.heli and S.heli.actor:IsValid() then S.heli.actor:K2_DestroyActor() end
  for _, p in ipairs(everyone()) do
    if not p.IsDead then
      p:SetActorHiddenInGame(true)
      p:SR_Die()
    end
    local t = p.Timeline_0
    t:SetPlaybackPosition(3.2, false, false)   -- past the death music
    t:SetPlayRate(8)
  end
end
local function home()
  local c = FindFirstOf("BP_MissionStartCircle_C")
  for _, p in ipairs(everyone()) do
    p:SetActorHiddenInGame(false)
    p.CharacterMovement:SetMovementMode(1, 0)
    p.ValidZombieTarget, p.allInputLocked = true, false
    p.Timeline_0:SetPlayRate(1)
    if c:IsValid() and p:GetDistanceTo(c) > 4000 then p:ReturnToTown() end   -- a player who lay downed (couch) is still out there
  end
  money.add(S.pay)
  local mine = P.save
  mine.escapes = (mine.escapes or 0) + 1
  zcore.save.soon()
  bus.emit("play_escaped", S.pay)
end

local function fly(dt)                         -- in, hovering, out
  local h = S.heli
  if not (h and h.actor:IsValid()) then return end
  h.clock = h.clock + dt
  if S.phase == "leaving" then pose(h, h.t + dt)
  elseif h.clock < ARRIVE then pose(h, THERE + (FAR - THERE) * (1 - h.clock / ARRIVE) ^ 1.6)
  else pose(h, HOVER0 + (h.clock - ARRIVE + THERE - HOVER0) % (HOVER1 - HOVER0)) end
end
-- One of them hangs on the ladder; the others are inside already (four on one ladder would be a knot).
function ride()
  local h = S.heli
  if not (h and h.actor:IsValid()) then return end
  local l = h.c:GetSocketLocation(FName("Ladder3"))
  for _, p in ipairs(S.riders) do
    if p:IsValid() then
      p.CurrentHealth = p.MaxHealth
      p:K2_SetActorLocation({X = l.X - 35, Y = l.Y, Z = l.Z - 20}, false, {}, true)
    end
  end
end

bus.on("tick", function(dt)
  if not S or dt <= 0 then return end
  if S.phase == "gone" then
    S.t = S.t + dt
    local p = UEHelpers.GetPlayer()
    local back = not p.IsDead and UEHelpers.GetGameModeBase().CurrentGamePhase == 0
    if back and S.t > 1.8 and not S.paid then S.paid, S.t = true, 0 home() end
    if S.paid then
      cover(1 - (S.t - .8) / .8)
      if S.t > 1.7 then S, C.escaping = nil, false end
    end
    return
  end
  if S.phase == "waiting" then
    S.left = S.left - dt
    if S.left <= 0 then offer() end
    return
  end
  if S.phase == "leaving" then
    S.t = S.t + dt
    fly(dt)
    ride()
    if S.t > LEAVE - BLACK then cover((S.t - (LEAVE - BLACK)) / BLACK, "", "") end
    if S.t > LEAVE then vanish() end
    return
  end

  local players = living()
  if S.phase == "ready" then
    local someone = false
    for _, p in ipairs(players) do someone = someone or inside(p, S.at) end
    if someone then
      if S.held == 0 then missions.sound("Interface/Interface_Confirm_Meta") end
      S.held = S.held + dt
      if S.held >= C.call then call() end
    else S.held = math.max(0, S.held - dt * .5) end                 -- a shove out of the ring only sets it back a little
  elseif S.phase == "called" then
    S.left, S.wave = S.left - dt, S.wave - dt
    if S.wave <= 0 then S.wave = 5 missions.horde(5, {at = S.at, min = 600, max = 950}) end
    if S.left <= ARRIVE and not S.heli then S.heli = chopper(S.at) end
    fly(dt)
    if S.left <= S.beep and S.left > 0 and players[1] then
      ui.pop(players[1], tostring(S.beep), {size = 48, color = ui.GOLD, seconds = .8})
      missions.sound("CountdownBeep/CountdownBeep_Meta")
      S.beep = S.beep - 1
    end
    if S.left <= 0 then arrived() end
  elseif S.phase == "boarding" then
    fly(dt)
    local all = #players > 0
    for _, p in ipairs(players) do all = all and inside(p, S.at) end
    if all then
      S.held = S.held + dt
      if S.held >= C.board then leave(players) end
    else S.held = math.max(0, S.held - dt * .5) end
  end
end)

bus.on("mission", function()
  drop()
  if P.rules.way ~= "chopper" or not bus.host() then return end
  local ticket = zcore.save.get("market", {}).ticket == 1     -- a Golden Ticket has its own way out
  if ticket then return end
  S = {phase = "waiting", left = (C.minutes or P.rules.after) * 60}
end)
bus.on("player_died", function() if S and not C.escaping then drop() end end)
bus.on("mission_end", function() if S and not C.escaping then drop() end end)
bus.on("level", function() S, C.escaping, veil = nil, false, nil end)     -- everything of the old level is gone already: only forget
bus.on("stop", drop)

-- While they leave, going down is not dying (the packs that care about deaths ask here).
local other = bus.hold_death
bus.hold_death = function(p)
  if C.escaping then return true end
  return other and other(p) or false
end
