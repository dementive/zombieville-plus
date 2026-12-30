-- Reviving: a player who goes down lies there for a while, and another can get them up by standing over them and holding A.
--   The game runs a death on one timer (Timeline_0): 0 the fall, 1.7 the death music, 3 the sound fades, 8 the guns are destroyed,
--   10 the ghost. It is stopped at 1.4, right after the fall, so there is nothing to undo, and our own clock runs instead.
--   Clock out: the timer goes on and the death is the game's own. Nobody left standing: the same, and the game takes them home.
local K = ...
local zcore = K.zcore
local UEHelpers = require("UEHelpers")

local R = {bleed = 30, hold = 3, near = 220, health = .5}    -- seconds to live, seconds to hold, how close, health on getting up
K.revive = R                                                 -- tests may shorten these
local FREEZE, TOO_LATE = 1.4, 1.65                           -- where the death's timer stops, and after which it is past saving

local down = {}                                 -- by player number: {left, held, lost, by = who is helping}
local meshes = {}                               -- what each looks like alive (the game swaps in a lying body)
local pending = {}                              -- by helper's number: the gun to put back in their hands once they let go of A
-- A is also the button of one of the guns, taken when it is let go: whoever helps gets back the gun they had.
local inhand = {}                               -- by character: the slot of the gun they hold
zcore.hooks.on("/Script/Exodus.PlayerCharacter:Multicast_ReadyWeapon", nil, function(self, slot) inhand[self:get():GetAddress()] = slot:get() end)

function K.downed(i) local s = down[i] return s ~= nil and not s.lost end
local function anyone_up(ps, but)
  for i, p in pairs(ps) do if i ~= but and not p.IsDead then return true end end
  return false
end
local function can_save(i, ps)                  -- just fallen, in a mission, with someone left to help
  local t = ps[i].Timeline_0
  return K.save.revive ~= false and anyone_up(ps, i) and UEHelpers.GetGameModeBase().CurrentGamePhase == 1
    and t:IsPlaying() and t:GetPlaybackPosition() < TOO_LATE
end
-- Packs end things when player 1 dies (the pet goes home, a gamble is lost). Going down is not dying: the bus asks here first.
zcore.bus.hold_death = function(p)
  if not (K.on and p.IsDead) or p.IsAGhost then return false end
  local _, ps, here = K.all()
  if not here or p:GetAddress() ~= ps[1]:GetAddress() then return false end
  local s = down[1]
  if s then return not s.lost and anyone_up(ps, 1) end
  return can_save(1, ps)
end

local function release_buttons(p)               -- a button held when they fell would stay "held"
  p:SR_SetAutoFiring(false)
  for i = 1, #p.InputStates do if p.InputStates[i] then p.InputStates[i] = false p:SR_InputChange(false, i - 1) end end
end

local function free(s, ps)                      -- whoever was helping has their hands back
  if s.by and ps[s.by] and ps[s.by]:IsValid() then ps[s.by].firingLocked = false end
  s.by = nil
end

local function get_up(i, ps, pc)
  local p = ps[i]
  if down[i] then free(down[i], ps) end
  local t = p.Timeline_0
  t:Stop()
  t:SetPlaybackPosition(0, false, false)
  t:SetPlayRate(1)
  p.IsDead = false
  p.CurrentHealth = p.MaxHealth * R.health
  p.ValidZombieTarget = true
  p.allInputLocked, p.firingLocked = false, false
  local mesh = meshes[i]
  if mesh and mesh:IsValid() then p.CustomMesh:SetSkeletalMeshAsset(mesh) end
  release_buttons(p)
  local fx = p.PostProcess                      -- whatever had begun of the fade to black
  if fx:IsValid() then fx.BlendWeight, fx.bEnabled = 0, true end
  if pc and pc:IsValid() then K.hud_stay(i) pc:UpdateHealthBar(R.health, false) end
  p:SR_GrantTemporaryInvuln()                   -- a moment to get away
  down[i] = nil
  zcore.bus.log("couch: player " .. i .. " is up again")
end

local function give_up(i, ps)                   -- the death goes on as the game's own
  free(down[i], ps)
  down[i].lost = true
  ps[i].Timeline_0:SetPlayRate(1)
  K.hud_leave(i)
end

---------------------------------------------------------------- what is shown over a downed player
local marks = {}
local function theirs()                         -- the name of the picture player 1's HUD has on the A gun, and the picture
  local pc1 = K.all()[1]
  local screen = pc1 and pc1.FullScreenCanvas
  local shown = screen and screen:IsValid() and screen.Glyph_Bottom.Brush.ResourceObject
  if shown and shown:IsValid() then return shown:GetFName():ToString(), shown end
  return "", nil
end
local function glyph()                          -- the A button, or the cross where the game is showing PlayStation's buttons
  local name, shown = theirs()
  if name:find("^playstation") then return shown end
  local path = "/Game/Widgets/ControllerGlyphs/xbox_button_a"
  LoadAsset(path)
  local t = StaticFindObject(path .. ".xbox_button_a")
  return t and t:IsValid() and t or nil
end
local function make(i)
  local ui = zcore.ui
  local m = {group = ui.group({x = 0, y = 0})}
  ui.box(m.group, {x = -68, y = -74, w = 136, h = 40, color = K.colors[i], radius = 20})
  ui.text(m.group, "DOWN", {x = 0, y = -73, size = 21, color = {1, 1, 1}, align = "center", font = "bold"})
  m.life = ui.bar(m.group, {x = -64, y = -28, w = 128, h = 15, color = {.85, .1, .08}})
  m.help = ui.group({x = 0, y = 0}, m.group)
  m.help.move(0, 100)                                        -- under the body, so it does not cover whoever stands there
  local keys, pic = i ~= 1 and K.count == 2 and theirs():find("^keyboard"), glyph()   -- with two, player 1 is the only helper
  if pic and not keys then
    ui.image(m.help, pic, {x = -74, y = -6, w = 34})
    ui.text(m.help, "Hold to revive", {x = -34, y = -3, size = 20, color = {1, 1, 1}, font = "bold"})
  else
    ui.text(m.help, "Hold E to revive", {x = 0, y = -3, size = 20, color = {1, 1, 1}, align = "center", font = "bold"})
  end
  m.progress = ui.bar(m.help, {x = -64, y = 30, w = 128, h = 17, color = {.25, .85, .3}})
  return m
end
local function draw(ps, paused)
  local hidden = paused or zcore.input.grabbed() or zcore.camera.flying()
  for i = 1, K.count do
    local s, m = down[i], marks[i]
    local on = s and not s.lost and not hidden
    if on then
      if not m then m = make(i) marks[i] = m end
      local l = ps[i]:K2_GetActorLocation()
      local x, y = zcore.ui.screen({X = l.X, Y = l.Y, Z = l.Z + 40})
      on = x ~= nil
      if on then
        m.group.move(x, y)
        m.life.set(s.left / R.bleed)
        m.help.show(s.near and true or false)
        m.progress.set(s.held / R.hold)
      end
    end
    if m then m.group.show(on and true or false) end
  end
end

---------------------------------------------------------------- the clock
local names = {}
local function key(n) local k = names[n] if not k then k = {KeyName = FName(n)} names[n] = k end return k end
local function holding(pc) return pc:IsInputKeyDown(key("Gamepad_FaceButton_Bottom")) or pc:IsInputKeyDown(key("E")) end

function K.revive_frame(ps, dt, paused)
  if paused then draw(ps, true) return end
  local pcs = K.all()
  local mission = UEHelpers.GetGameModeBase().CurrentGamePhase == 1
  local standing = anyone_up(ps)
  local at = {}
  for i, p in ipairs(ps) do at[i] = p:K2_GetActorLocation() end
  local function apart(i, j) return (at[i].X - at[j].X) ^ 2 + (at[i].Y - at[j].Y) ^ 2 end
  local busy = {}                               -- one pair of hands gets one player up at a time
  for i, p in ipairs(ps) do
    local s = down[i]
    if not p.IsDead then
      local mesh = p.CustomMesh.SkeletalMeshAsset
      if mesh:IsValid() and not s then meshes[i] = mesh end
      if s then free(s, ps) p.Timeline_0:SetPlayRate(1) down[i] = nil end     -- the game brought them back itself
    elseif p.IsAGhost then
      if s then free(s, ps) down[i] = nil end
    elseif not s then
      if can_save(i, ps) then
        down[i] = {left = R.bleed, held = 0}
        zcore.bus.log("couch: player " .. i .. " is down")
      end
    elseif not s.lost then
      local t = p.Timeline_0
      K.hud_stay(i)
      if not mission then get_up(i, ps, pcs[i])                               -- the mission is over: nobody stays behind
      elseif not standing then give_up(i, ps)
      else
        if not s.frozen and t:GetPlaybackPosition() >= FREEZE then t:SetPlayRate(0) s.frozen = true end
        local helper, closest
        s.near = false
        for j, other in ipairs(ps) do
          if j ~= i and not other.IsDead and apart(i, j) < R.near ^ 2 then
            s.near = true
            if not busy[j] and holding(pcs[j]) then
              local d = j == s.by and -1 or apart(i, j)          -- whoever began it keeps it
              if not closest or d < closest then helper, closest = j, d end
            end
          end
        end
        if helper ~= s.by then                    -- reviving takes both hands: no shooting meanwhile
          free(s, ps)
          s.held = 0
          s.by = helper
          if helper then ps[helper].firingLocked = true end
        end
        if helper then
          busy[helper] = true
          pending[helper] = pending[helper] or {slot = inhand[ps[helper]:GetAddress()] or 0, free = 0}
          s.held = s.held + dt
          if s.held >= R.hold then get_up(i, ps, pcs[i]) end
        else
          s.left = s.left - dt
          if s.left <= 0 then give_up(i, ps) end
        end
      end
    end
  end
  for i, w in pairs(pending) do
    if holding(pcs[i]) then w.free = 0
    else
      w.free = w.free + dt
      if w.free > .15 then                                 -- the game has taken A's gun by now
        if not ps[i].IsDead then ps[i]:SR_ReadyWeapon(w.slot) end
        pending[i] = nil
      end
    end
  end
  draw(ps)
end
zcore.bus.on("level", function() down, meshes, marks, pending, inhand = {}, {}, {}, {}, {} end)
