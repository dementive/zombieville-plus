-- The HUD for two to four. The game makes a whole HUD for each player, one on top of the other. Each is taken apart here:
-- one block per player in a corner (1 bottom left, 2 bottom right, 3 top left, 4 top right), and the difficulty skulls once, top middle.
-- A block is money at the screen's edge, then health, then the guns.
local K = ...
local zcore = K.zcore
local lay = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")

local M, BLOCK, GUN, BAR = 30, 336, .82, .75    -- screen margin, block width, size of the guns, size of the health bar

local function names(s) local t = {} for n in s:gmatch("%S+") do t[n] = true end return t end
local HEALTH = names("Healthbar_Interior StaminaBar_Top Healthbar_Interior_1 Healthbar_Frame")
local GUNS = names("WeaponBG_1 WeaponBG_2 WeaponBG_3 WeaponBG_4 WeaponIcon_1 WeaponIcon_2 WeaponIcon_3 WeaponIcon_4 Ammo_1 Ammo_2 Ammo_3 Ammo_4 " ..
  "Aura1 Aura2 Aura3 Aura4 TraitName TraitDescription HoldText HoldArrow_Top HoldArrow_Bottom HoldArrow_Left HoldArrow_Right " ..
  "Glyph_FireButton TextBlock_0 Glyph_Bottom Glyph_Top Glyph_Left Glyph_Right")
local MONEY = names("MoneyIcon Money_HorizontalBox MoneyTalley")
local GONE = names("Heart")
local SKULLS = names("SkullBar SkullBar_Red SkullBar_Purple")
local BIGSKULL = names("HighDifficultySkull HighDifficultySkullAura HighDifficultyText")

local function on_right(i) return i % 2 == 0 end
local function place(i, H)                      -- the three heights of a block: money, health, guns
  if i <= 2 then
    local money = H - M - 48
    return money, money - 8 - 35, money - 8 - 35 - 14 - 318 * GUN
  end
  return M, M + 48 + 8, M + 48 + 8 + 35 + 14
end

local kept = {}                                 -- where the game had each piece: by screen (its address) and name
local corner, tucked = {}, {}                   -- by player: their health and money pieces, and whether those are hidden
local function put(slot, w, x, y, sx, sy)
  slot:SetAnchors({Minimum = {X = 0, Y = 0}, Maximum = {X = 0, Y = 0}})
  slot:SetPosition({X = x, Y = y})
  w:SetRenderTransformPivot({X = 0, Y = 0})
  w:SetRenderScale({X = sx, Y = sy or sx})
end
local function frame()                          -- the size of the screen in the HUD's own units
  local pcs = K.all()
  local v, s = lay:GetViewportSize(pcs[1]), lay:GetViewportScale(pcs[1])
  return v.X / s, v.Y / s
end

local function arrange(screen, i, W, H)
  local canvas = screen.Canvas
  if not canvas:IsValid() then return end
  local right = on_right(i)
  local left = right and W - M - BLOCK or M
  local moneyY, healthY, gunsTop = place(i, H)
  local was = kept[screen:GetAddress()]
  if not was then was = {} kept[screen:GetAddress()] = was end
  corner[i] = corner[i] or {}
  for c = 0, canvas:GetChildrenCount() - 1 do
    local w = canvas:GetChildAt(c)
    local n = w:GetFName():ToString()
    local slot = lay:SlotAsCanvasSlot(w)
    if slot:IsValid() then
      if not was[n] then local p = slot:GetPosition() was[n] = {p.X, p.Y} end
      local x, y = was[n][1], was[n][2]
      if GUNS[n] then put(slot, w, left + (BLOCK - 318 * GUN) / 2 + (x + 342) * GUN, gunsTop + (y + 337) * GUN, GUN)
      elseif HEALTH[n] then
        if not right then put(slot, w, left + 64 + (x - 95) * BAR, healthY + (y - 42) * BAR, BAR)
        else put(slot, w, left + BLOCK - 64 - (x - 95) * BAR, healthY + (y - 42) * BAR, -BAR, BAR) end    -- mirrored
      elseif GONE[n] then w:SetRenderOpacity(0)
      elseif MONEY[n] then
        if n == "MoneyIcon" then put(slot, w, right and left + BLOCK - 53 or left + 3, moneyY, .8)
        else                                                              -- the amount, and the game's "+ $40" beside it
          local edge = right and 1 or 0
          local from = n == "MoneyTalley" and 229 or 64
          put(slot, w, right and left + BLOCK - from or left + from, moneyY + (n == "MoneyTalley" and 10 or 2), n == "MoneyTalley" and 1 or .95)
          slot:SetAutoSize(true)
          slot:SetAlignment({X = edge, Y = 0})
          w:SetRenderTransformPivot({X = edge, Y = 0})
        end
      elseif i > 1 then w:SetRenderOpacity(0)                             -- shared things: player 1's copy shows them
      elseif SKULLS[n] then put(slot, w, W / 2 - 204, 14, 1)
      elseif BIGSKULL[n] then put(slot, w, W / 2 + x + 80, y, 1)
      end
      if i > 1 and (HEALTH[n] or MONEY[n]) then corner[i][n] = w end
    end
  end
end

-- A ghost's health and money slide off the screen to the left, which from a right-hand corner is across the picture. Those of players
-- 2 and on are hidden instead (player 1's slide off their own edge).
local function tuck(i, dead)
  for n, w in pairs(corner[i] or {}) do
    if w:IsValid() then
      local t = w.RenderTransform.Translation
      if dead then w:SetRenderOpacity(0)
      else
        if math.abs(t.X) > .5 then w:SetRenderTranslation({X = 0, Y = t.Y}) end
        if tucked[i] and n ~= "MoneyTalley" then w:SetRenderOpacity(1) end
      end
    end
  end
  tucked[i] = dead
end

-- Going down, the game starts its dying animation on that player's HUD at once: everything slides away, player 1's guns into the
-- middle of the picture. While they can still be got up it stays where it is; if nobody comes, the animation is played after all.
local function screen_of(i) local pcs = K.all() local s = pcs[i] and pcs[i].FullScreenCanvas return s and s:IsValid() and s or nil end
local function home(w)
  local t = w.RenderTransform.Translation
  if math.abs(t.X) > .5 then w:SetRenderTranslation({X = 0, Y = t.Y}) end
end
function K.hud_stay(i)
  local screen = screen_of(i)
  if not screen then return end
  screen:StopAnimation(screen.RIP)
  local canvas = screen.Canvas
  for c = 0, canvas:GetChildrenCount() - 1 do
    local w = canvas:GetChildAt(c)
    local n = w:GetFName():ToString()
    home(w)
    if HEALTH[n] or MONEY[n] then w:SetRenderOpacity(1) end
    if n == "Money_HorizontalBox" then for j = 0, w:GetChildrenCount() - 1 do home(w:GetChildAt(j)) end end   -- the amount slides by itself
  end
end
function K.hud_leave(i)
  local screen = screen_of(i)
  if screen then screen:PlayAnimation(screen.RIP, 0, 1, 0, 1, false) end
end

-- Button pictures: the game only swaps player 1's to the gamepad. The others always have one.
local PICS = {Glyph_Top = "button_y", Glyph_Bottom = "button_a", Glyph_Left = "button_x", Glyph_Right = "button_b", Glyph_FireButton = "rt"}
local function keys_on(tex) if not tex:IsValid() then return false end local n = tex:GetFName():ToString() return n:find("^keyboard") or n:find("^mouse") end
local function pictures(pc1, pc)
  local one, two = pc1.FullScreenCanvas, pc.FullScreenCanvas
  if not (one:IsValid() and two:IsValid()) then return end
  for name, button in pairs(PICS) do
    local w = two[name]
    if w:IsValid() and keys_on(w.Brush.ResourceObject) then
      local tex = one[name].Brush.ResourceObject                           -- player 1's, if that is a gamepad picture
      if not tex:IsValid() or keys_on(tex) then
        local path = "/Game/Widgets/ControllerGlyphs/xbox_" .. button
        LoadAsset(path)
        tex = StaticFindObject(path .. ".xbox_" .. button)
      end
      if tex:IsValid() then w:SetBrushFromTexture(tex, false) end
    end
  end
end

-- the game's animations put things back now and then, so this runs every second
function K.hud_arrange()
  local pcs, _, here = K.all()
  if not here then return end
  local W, H = frame()
  for i, pc in ipairs(pcs) do
    local screen = pc.FullScreenCanvas
    if screen:IsValid() then arrange(screen, i, W, H) end
    if i > 1 then pictures(pcs[1], pc) end
  end
end

---------------------------------------------------------------- our own marks: the badges and a tag over each head
local marks
local covered = false                           -- a shop or one of our menus is up: the corner blocks would lie over it
local function blocks(on)
  for _, pc in pairs((K.all())) do
    local s = pc.FullScreenCanvas
    if s:IsValid() then s:SetRenderOpacity(on and 1 or 0) end
  end
end
local function make()
  local ui = zcore.ui
  local W, H = 1920, 1080
  local m = {group = ui.group({x = 0, y = 0}), tags = {}, badges = {}}
  for i = 1, K.count do
    local color = K.colors[i]
    local _, healthY = place(i, H)
    local bx = on_right(i) and W - M - 56 or M
    local badge = ui.group({x = 0, y = 0}, m.group)
    ui.box(badge, {x = bx, y = healthY, w = 56, h = 35, color = color, radius = 8})
    ui.text(badge, "P" .. i, {x = bx + 28, y = healthY + 2, size = 22, color = {1, 1, 1}, align = "center", font = "bold"})
    m.badges[i] = badge
    local tag = ui.group({x = 0, y = 0}, m.group)
    ui.box(tag, {x = -26, y = -30, w = 52, h = 30, color = color, radius = 15})
    ui.text(tag, "P" .. i, {x = 0, y = -29, size = 19, color = {1, 1, 1}, align = "center", font = "bold"})
    m.tags[i] = tag
  end
  return m
end
function K.hud_frame(ps, paused)
  if not marks then marks = make() K.hud_arrange() end
  for i = 2, K.count do tuck(i, ps[i].IsDead and not K.downed(i)) end       -- downed, and not yet gone: their block stays
  local g = K.instance()
  local menu = g.InAShop or zcore.ui.open_menu ~= nil
  if menu ~= covered then covered = menu blocks(not menu) end
  local show = not (paused or zcore.input.grabbed() or zcore.camera.flying() or g.InAShop)
  if show ~= marks.shown then marks.shown = show marks.group.show(show) end
  if not show then return end
  for i, p in ipairs(ps) do
    local l = p:K2_GetActorLocation()
    local x, y = zcore.ui.screen({X = l.X, Y = l.Y, Z = l.Z + 150})
    marks.badges[i].show(not p.IsDead or K.downed(i))                       -- it goes with the health bar
    local signed = K.downed(i) or K.at_board[i] or (i == 1 and zcore.stands.near ~= nil)      -- a sign stands there
    marks.tags[i].show(x ~= nil and not signed)
    if x then marks.tags[i].move(x, y) end
  end
end
zcore.bus.on("level", function() marks, kept, corner, tucked, covered = nil, {}, {}, {}, false end)
