-- The mod's boards that are everyone's: maps and jobs. Whoever walks up presses X, and their gamepad runs the board until it is closed
-- (our menus listen to player 1, so their gamepad is lent to player 1 for that long, as with the town's shops).
-- The mod's stalls that sell things to one person (armor, the market) stay player 1's.
local K = ...
local zcore = K.zcore
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local SHARED = {"maps", "jobs"}
local X = {KeyName = FName("Gamepad_FaceButton_Left")}

local open                                      -- the visit while it lasts
local at, lit = {}, {}                          -- by player: the board they stand at; by board: its sign is lit for one of the others
K.at_board = at                                 -- their name tag makes way for the sign

local function sign(d, on)                      -- player 1's own visits light it by themselves (zcore.stands)
  if zcore.stands.near == d then lit[d.id] = nil return end
  if (lit[d.id] or false) == on then return end
  lit[d.id] = on or nil
  if d.prompt and d.prompt:IsValid() then d.prompt:SetVisibility(on, true) if on then d.prompt:Activate(true) end end
end
local function board(p)                         -- the shared board this character is at
  local l = p:K2_GetActorLocation()
  for _, id in ipairs(SHARED) do
    local d = zcore.stands.defs[id]
    if d and (l.X - d.at[1]) ^ 2 + (l.Y - d.at[2]) ^ 2 < (d.radius or 230) ^ 2 then return d end
  end
end
local function locked(ps, on) for _, p in pairs(ps) do if p:IsValid() then p.allInputLocked = on end end end

local function finish(pcs, ps)
  local o = open
  open, K.shopping = nil, false
  if pcs[1] and pcs[1]:IsValid() then GS:SetPlayerControllerID(pcs[1], o.pad1) end
  locked(ps, false)
end
local function begin(i, d, pcs, ps)
  open = {pad1 = GS:GetPlayerControllerID(pcs[1])}
  K.shopping = true                             -- the others stand still meanwhile
  sign(d, false)
  GS:SetPlayerControllerID(pcs[1], GS:GetPlayerControllerID(pcs[i]))        -- swaps the two gamepads
  locked(ps, true)
  zcore.bus.log("couch: player " .. i .. " reads the " .. d.id .. " board")
  zcore.bus.guard(d, "board " .. d.id, d.open, d)
end

function K.stand_frame(pcs, ps)
  if open then
    if not (zcore.ui.open_menu or zcore.input.grabbed() or zcore.input.release) then finish(pcs, ps) end
    return
  end
  local busy = not zcore.bus.in_town or zcore.ui.open_menu or K.shopping
  local wanted = {}
  for i = 2, K.count do
    local d = not busy and board(ps[i]) or nil
    if d then
      wanted[d.id] = true
      ps[i].firingLocked = true                  -- or X also fires the gun
      if pcs[i]:WasInputKeyJustPressed(X) then at[i] = d begin(i, d, pcs, ps) return end
    elseif at[i] then ps[i].firingLocked = false end
    at[i] = d
  end
  for _, id in ipairs(SHARED) do
    local d = zcore.stands.defs[id]
    if d then sign(d, wanted[id] or false) end
  end
end
zcore.bus.on("level", function()
  open, lit = nil, {}
  for i in pairs(at) do at[i] = nil end
end)
