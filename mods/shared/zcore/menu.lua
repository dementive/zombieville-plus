-- zcore.menu: every shop, board and list of the mod, in the look of the game's own shops. Opened with ui.menu (a list) or ui.shop
-- (icon grid on the left, info panel on the right, like PERKS). Mouse, keyboard and gamepad work by themselves; long texts get smaller,
-- wrap, and are cut off with "..." at last, so nothing ever runs out of its box.
--
--   ui.shop{title = "ARMORY", items = items, close = function() end}
--   ui.menu{title = "JOBS", text = "One line under the title", items = items, panel = true}     panel = true: a list WITH the info panel
--     more options: tabs = {{label = "Hats", items = ...}, ...} instead of items     tab = 2, at = 5 (what is selected at first)
--                   pause = true (stops the game: use it during missions)     rows, columns, w (width of a list)
--                   key = function(key, menu) end (keys the menu does not use itself)
--   items is a list, or a FUNCTION that returns the list: then the menu asks again after every purchase and shows the new state by itself.
--   One item:
--     label = "Riot shield", icon = pack.art("shield.png"), tint = {1,1,1}         icon: a file, or "/Game/..." for one of the game's
--     detail = "What it does. As long as you like."         shown in the panel, or under the label in a plain list (two lines at most)
--     facts = {{"Armor", "+20%"}, {"Speed", "-5%", ui.RED}}                        up to 6 short lines in the panel
--     price = 5000, buy = function(item, menu) end          the menu shows the price (red when it is too much), checks and TAKES the money
--                                                           with the right sounds, then calls buy
--     pick = function(item, menu) end                       what a click does when there is nothing to pay (put it on, start the job ...)
--     owned = true, worn = true                             bought / in use: bright frame and a word on the icon (owned things cost nothing)
--     locked = "Survive to 5 skulls first"                  a padlock; the reason is shown, and a click does nothing
--     off = true                                            grey and cannot be picked      note = "NEW" (short word at the right or on the icon)
--     level = 2, levels = 5                                 little yellow squares as in the Perks shop, one for each level, six at most (also with price, owned, worn)
--     action = "Put on", alt = function(item, menu) end, alt_action = "Sell"       words for click and for the second button (R, gamepad X)
--     head = true                                           (lists) a heading that cannot be selected
--     on = true | false,  value = 0..1 (+ note),  turn = function(item, menu, dir, value) end      (lists) a switch or a slider: left and right
--                                                           call turn with dir -1 or 1; clicking on the slider gives value 0..1
--   The menu: menu.refresh() ask for the items again   menu.refresh(items, text)   menu.close()   menu.item() what is selected
--             menu.say("Not enough money", ui.RED) a short message   menu.at   menu.set_tab(2)
--   A menu opened from inside another one comes back to it when it closes.
local M = {}
local B, U, I = require("zcore.bus"), require("zcore.ui"), require("zcore.input")
local UEHelpers = require("UEHelpers")
local WL, GS = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary"), StaticFindObject("/Script/Engine.Default__GameplayStatics")
local max, min, floor, abs = math.max, math.min, math.floor, math.abs
local FILL, EDGE = {.026, .031, .040, .90}, {.88, .88, .88}                        -- the game's window
local TILE, OWN, HOT = {.012, .014, .016}, {.165, .184, .209}, {.80, .80, .80}     -- frames of its icons: normal, bought, selected
local SOFT, GREEN, RED = {.469, .523, .592}, {.314, .543, .084}, {.80, .07, .04}
local GOLD = {1, .52, .02}
local GLYPH = "/Game/Widgets/ControllerGlyphs/"

-- the whole screen as 1920 x 1080 with the middle in the middle: where is the mouse?
local function mouse()
  local p = UEHelpers.GetPlayer()
  local v, s, k = WL:GetMousePositionOnViewport(p), WL:GetViewportSize(p), WL:GetViewportScale(p)
  return v.X - s.X / k / 2 + 960, v.Y - s.Y / k / 2 + 540
end
local function hud(on)
  local pc = UEHelpers.GetPlayerController()
  if pc:IsValid() and pc:GetClass():GetFName():ToString() == "BP_NewPlayerController_C" then
    local c = pc.FullScreenCanvas
    if c and c:IsValid() then c:SetRenderOpacity(on and 1 or 0) end
  end
end
-- a sign for a button: the game's own picture where it has one, else a drawn key
local PAD = {pick = {"xbox_button_a", "playstation_button_cross"}, alt = {"xbox_button_x", "playstation_button_square"}, exit = {"xbox_button_b", "playstation_button_circle"}}
local function sign(parent, what, x, y)
  local g = U.group({x = x, y = y, w = 46, h = 46}, parent)
  local d, brand = I.device()
  local pic = d == "gamepad" and PAD[what][brand == "playstation" and 2 or 1] or what == "pick" and "mouse_left" or nil
  local t = pic and StaticFindObject(GLYPH .. pic .. "." .. pic)
  if t and t:IsValid() then U.image(g, t, {w = 46, h = 46})
  else
    U.box(g, {x = 3, y = 3, w = 40, h = 40, radius = 9, color = {.75, .75, .75}, edge = {.2, .2, .2}, line = 3})
    U.text(g, d == "gamepad" and "X" or "R", {x = 23, y = 7, size = 20, color = {.02, .02, .02}, outline = 0, align = "center"})
  end
  return g
end
local function lock(parent, x, y, k)                                               -- a padlock out of two boxes, k = size
  local g = U.group({x = x, y = y, w = k, h = k}, parent)
  U.box(g, {x = k * .27, y = k * .06, w = k * .46, h = k * .62, radius = k * .22, color = {0, 0, 0, 0}, edge = {.42, .44, .47}, line = k * .1})
  U.box(g, {x = k * .14, y = k * .42, w = k * .72, h = k * .5, radius = k * .1, color = {.62, .42, .10}, edge = {.05, .04, .02}, line = max(2, k * .05)})
  U.box(g, {x = k * .44, y = k * .56, w = k * .12, h = k * .22, radius = k * .05, color = {.05, .04, .02}})
  return g
end

function M.open(o)
  local money = require("zcore.money")
  local grid, panel = o.grid, o.grid or o.panel
  local COLS = grid and (o.columns or (panel and 7)) or 1
  local ROWS = o.rows or (grid and 4 or 7)
  local CW, CH = grid and 158 or 0, grid and 158 or 92
  local W = grid and COLS * CW + 70 or o.w or (panel and 1100 or 1040)
  local TOP = (o.tabs and 80 or 24) + (grid and 4 or 0)
  local H = TOP + ROWS * CH + 112
  local PW, PH = 489, max(697, min(H, 740))
  local X = panel and (1920 - W - 22 - PW) / 2 or (1920 - W) / 2
  local Y = max(150, (1080 - H) / 2 + 40)
  local born = os.clock()
  local m = {at = o.at or 1, top = 1, open = true, items = {}, tab = o.tab or 1, parent = U.open_menu}
  if m.parent then m.parent.g.show(false) m.parent.dark.show(false) else hud(false) end
  m.dark = U.box(nil, {x = 0, y = 0, w = 6000, h = 4000, color = {0, 0, 0, o.pause and .6 or .45}, radius = 0, anchor = "center", z = 80})
  local g = U.group({w = 1920, h = 1080, anchor = "center", z = 81})
  m.g = g
  -- title and money, above the window like in the game's shops
  U.text(g, "", {x = 960, y = Y - 118, size = 45, font = "regular", align = "center", color = o.color or U.WHITE, outline = 4}).fit(o.title or "", 1000)
  m.text = U.text(g, "", {x = 960, y = Y - 46, size = 22, font = "regular", align = "center", outline = 3})
  local function line(t) m.line = t or "" m.text.color(U.WHITE) m.text.fit(m.line, 1300) end
  line(o.text)
  m.line_is = line
  local purse
  local function show_money()
    local any = o.money
    if any == nil then for _, e in ipairs(m.items) do if e.price then any = true break end end end
    if any and not purse then
      local icon = StaticFindObject("/Game/Widgets/MainHUD/Mat/M_CashIcon.M_CashIcon")
      if icon and icon:IsValid() then U.image(g, icon, {x = X - 2, y = Y - 70, w = 60, h = 60}) end
      purse = U.text(g, "", {x = X + 58, y = Y - 62, size = 30, font = "regular", color = {.30, .43, .16}, outline = 4})
    end
    if purse then purse.set(money.text(money.get())) end
  end
  U.box(g, {x = X, y = Y, w = W, h = H, edge = EDGE, line = 7, radius = 44, color = FILL})

  ---------------------------------------------------------------- tabs
  local tabs = {}
  if o.tabs then
    local n = #o.tabs
    local w = min(230, (W - 56) / n)
    for i, t in ipairs(o.tabs) do
      local c = {x = X + W / 2 + (i - 1 - n / 2) * w + 4, y = Y + 18, w = w - 8, h = 50}
      c.cold = U.box(g, {x = c.x, y = c.y, w = c.w, h = c.h, radius = 14, color = {.012, .014, .018, .9}})
      c.hot = U.box(g, {x = c.x, y = c.y, w = c.w, h = c.h, radius = 14, color = {.13, .15, .18, 1}, edge = HOT, line = 4})
      c.name = U.text(g, "", {x = c.x + c.w / 2, y = c.y + 9, size = 22, font = "regular", align = "center", outline = 0})
      c.name.fit(t.label, c.w - 20)
      tabs[i] = c
    end
  end

  ---------------------------------------------------------------- cells: icons or rows
  local cells = {}
  m.cells = cells -- for tests
  local function cell_grid(i)
    local c = {x = X + 41 + ((i - 1) % COLS) * CW, y = Y + TOP + floor((i - 1) / COLS) * CH, w = 144, h = 144}
    c.g = U.group({x = c.x, y = c.y, w = 144, h = 144}, g)
    c.back = U.box(c.g, {w = 144, h = 144, radius = 12, color = {.006, .007, .009, .95}})
    c.word = U.text(c.g, "", {x = 72, y = 22, size = 20, font = "regular", align = "center", wrap = 124, outline = 0, color = SOFT})
    return c
  end
  local function cell_grid_draw(c, e, hot)
    if e.icon then
      if c.icon then c.icon.set(e.icon) else c.icon = U.image(c.g, e.icon, {x = 8, y = 8, w = 128, h = 128, z = 1}) end
      local t = e.tint or {1, 1, 1}
      local k = e.locked and .16 or e.off and .3 or 1
      c.icon.color({t[1] * k, t[2] * k, t[3] * k})
    end
    if c.icon then c.icon.show(e.icon ~= nil) end
    if e.icon then c.word.set("") else c.word.fit(e.label or "", 124, 84) end
    -- a strip at the bottom: the price, or what it is
    local s, col
    if e.locked then s = nil elseif e.worn then s, col = e.worn == true and "IN USE" or e.worn, {.45, .85, .15}
    elseif e.owned then s, col = e.owned == true and "OWNED" or e.owned, {.75, .78, .82}
    elseif e.price and not e.levels then s, col = money.text(e.price), money.get() >= e.price and {.42, .72, .12} or RED
    elseif e.note then s, col = e.note, e.note_color or GOLD end
    if s == "" then s = nil end                      -- "in use" without a word to say: the green frame says it, no empty bar over the picture
    if s and not c.strip then
      c.strip = U.box(c.g, {x = 6, y = 106, w = 132, h = 32, radius = 8, color = {0, 0, 0, .74}, z = 2})
      c.tag = U.text(c.g, "", {x = 72, y = 109, size = 19, font = "regular", align = "center", outline = 2, z = 3})
    end
    if c.icon then local k = s and (e.levels and 84 or 100) or 128 c.icon.size(k, k) c.icon.move((144 - k) / 2, s and 5 or 8) end -- the whole icon stays visible
    if c.strip then c.strip.show(s ~= nil) c.tag.show(s ~= nil) if s then c.tag.fit(s, 122) c.tag.color(e.off and U.GREY or col) end end
    -- one square for each level (six at most: then each stands for more than one); above the strip when there is one
    local n = min(6, e.levels or 0)
    if n > 0 and not c.dots then c.dots = {} end
    if c.dots then
      for k = #c.dots + 1, n do c.dots[k] = U.box(c.g, {w = 15, h = 14, radius = 3, color = {.03, .04, .05}, edge = {.07, .085, .1}, line = 2, z = 3}) end
      for k = 1, #c.dots do
        c.dots[k].show(k <= n)
        if k <= n then c.dots[k].move(72 - n * 10 + 2.5 + (k - 1) * 20, s and 89 or 120) local on = (e.level or 0) / e.levels >= k / n - .001 c.dots[k].lit = on c.dots[k].color(on and {1, .55, .03} or {.03, .04, .05}) end
      end
    end
    if e.locked and not c.lock then c.lock = lock(c.g, 40, 36, 64) c.lock.w.Slot:SetZOrder(3) end
    if c.lock then c.lock.show(e.locked and true or false) end
    local f = hot and HOT or e.worn and {.25, .55, .06} or (e.owned or (e.level or 0) > 0) and {.24, .265, .30} or TILE
    if not c.frame then c.frame = U.box(c.g, {w = 144, h = 144, radius = 12, color = {0, 0, 0, 0}, edge = f, line = 6, z = 4}) c.f = f
    elseif c.f ~= f then c.frame.edge(f) c.f = f end
    if c.grown ~= hot then c.grown = hot c.g.scale(hot and 1.05 or 1) end
  end
  local NOTE = 250
  local function cell_row(i)
    local c = {x = X + 28, y = Y + TOP + (i - 1) * CH, w = W - 56, h = CH - 10}
    c.g = U.group({x = c.x, y = c.y, w = c.w, h = c.h}, g)
    c.cold = U.box(c.g, {w = c.w, h = c.h, radius = 14, color = {.010, .012, .015, .92}})
    c.frame = U.box(c.g, {w = c.w, h = c.h, radius = 14, color = {.075, .085, .105, 1}, edge = HOT, line = 5})
    c.room = c.w - 106 - NOTE
    c.label = U.text(c.g, "", {x = 28, y = 9, size = 26, font = "regular", outline = 0})
    c.detail = U.text(c.g, "", {x = 28, y = 47, size = 19, font = "regular", color = SOFT, outline = 0, wrap = c.room})
    c.note = U.text(c.g, "", {x = c.w - 24, y = 22, size = 25, font = "regular", align = "right", outline = 2})
    c.head = U.text(c.g, "", {x = 28, y = 34, size = 24, font = "regular", color = GOLD, outline = 0})
    return c
  end
  local function cell_row_draw(c, e, hot)
    c.cold.show(not e.head) c.frame.show(hot)
    c.head.set(e.head and e.label or "") c.label.show(not e.head) c.detail.show(not e.head) c.note.show(not e.head)
    if c.sw then c.sw.show(e.on ~= nil) end
    if c.bar then c.bar.show(e.value ~= nil) end
    if c.icon then c.icon.show(e.icon ~= nil and not e.head) end
    if c.lock then c.lock.show(e.locked and true or false) end
    if e.head then return end
    local x = 28
    if e.icon then
      if c.icon then c.icon.set(e.icon) else c.icon = U.image(c.g, e.icon, {x = 14, y = (c.h - 62) / 2, w = 62, h = 62}) end
      local t, k = e.tint or {1, 1, 1}, (e.locked or e.off) and .25 or 1
      c.icon.color({t[1] * k, t[2] * k, t[3] * k}) x = 92
    end
    if e.locked and not c.lock then c.lock = lock(c.g, c.w - 70, (c.h - 46) / 2, 46) end
    local detail = e.locked and type(e.locked) == "string" and e.locked or e.detail
    local has = detail and detail ~= "" and not panel
    c.label.fit(e.label or "", c.room)
    c.label.color((e.off or e.locked) and U.GREY or e.color or U.WHITE)
    if has then c.detail.fit(detail, c.room, 46) end
    c.detail.show(has or false)
    c.detail.color(e.locked and {.75, .35, .12} or SOFT)
    local tall = 0 if has then local _, b = c.detail.measure() tall = b end
    local y = has and max(3, (c.h - 34 - tall) / 2) or (c.h - 34) / 2
    c.label.move(x, y) c.detail.move(x, y + 34)
    local s, col = e.note or "", e.note_color or {.75, .78, .82}
    if e.locked then s = "" elseif e.worn then s, col = e.worn == true and "In use" or e.worn, {.45, .85, .15} elseif e.owned then s = e.owned == true and "Owned" or e.owned
    elseif e.price then s, col = money.text(e.price), money.get() >= e.price and {.42, .72, .12} or RED end
    if e.off then col = U.GREY end
    if e.on ~= nil then
      if not c.sw then
        c.sw = U.group({x = c.w - 112, y = (c.h - 42) / 2, w = 88, h = 42}, c.g)
        c.sw.back = U.box(c.sw, {w = 88, h = 42, radius = 21, color = GREEN, edge = {.02, .02, .03}, line = 3})
        c.sw.knob = U.box(c.sw, {x = 49, y = 5, w = 32, h = 32, radius = 16, color = {.85, .85, .85}})
      end
      c.sw.back.color(e.on and {.10, .42, .06} or {.05, .055, .065}) c.sw.knob.move(e.on and 50 or 6)
      s = ""
    end
    local nx, ny = c.w - 24, (c.h - 32) / 2
    if e.value then
      if not c.bar then c.bar = U.bar(c.g, {x = c.w - NOTE - 4, y = c.h - 32, w = NOTE - 20, h = 18, color = {1, .45, .03}}) end
      c.bar.set(e.value) ny = 11
    end
    if e.arrows and hot then s = "<  " .. s .. "  >" end
    c.note.fit(s, NOTE - 20) c.note.color(col) c.note.move(nx, ny)
  end
  local new_cell, draw_cell = grid and cell_grid or cell_row, grid and cell_grid_draw or cell_row_draw

  ---------------------------------------------------------------- the panel on the right
  local P
  if panel then
    P = {x = X + W + 22, cx = X + W + 22 + PW / 2}
    U.box(g, {x = P.x, y = Y, w = PW, h = PH, edge = EDGE, line = 7, radius = 44, color = FILL})
    P.pic = U.group({x = P.cx - 80, y = Y + 24, w = 160, h = 160}, g)
    U.box(P.pic, {w = 160, h = 160, radius = 14, color = {0, 0, 0, .8}})
    P.name = U.text(g, "", {x = P.cx, y = Y + 194, size = 29, font = "regular", align = "center", outline = 0})
    P.l1 = U.box(g, {x = P.x + 28, y = Y + 246, w = PW - 56, h = 3, radius = 1, color = {.6, .62, .65, .5}})
    P.info = U.text(g, "", {x = P.cx, y = Y + 262, size = 20, font = "regular", align = "center", wrap = PW - 64, color = SOFT, outline = 0})
    P.l2 = U.box(g, {x = P.x + 28, y = Y + PH - 184, w = PW - 56, h = 3, radius = 1, color = {.6, .62, .65, .5}})
    P.state = U.text(g, "", {x = P.cx, y = Y + PH - 172, size = 34, font = "regular", align = "center", outline = 5})
    P.why = U.text(g, "", {x = P.cx, y = Y + PH - 168, size = 22, font = "regular", align = "center", outline = 2, wrap = PW - 64})
    P.facts = {}
  end
  local function words(e)
    if e.locked or e.off then return nil end
    if e.price and not e.owned then return e.action or "Buy" end
    if e.pick then return e.action or (e.worn and "Take off" or e.owned and "Use" or "Choose") end
  end
  local function draw_panel(e)
    if not P then return end
    e = e or {}
    if e.icon then if P.icon then P.icon.set(e.icon) else P.icon = U.image(P.pic, e.icon, {x = 8, y = 8, w = 144, h = 144}) end
      local t, k = e.tint or {1, 1, 1}, e.locked and .2 or 1 P.icon.color({t[1] * k, t[2] * k, t[3] * k}) end
    P.pic.show(e.icon ~= nil)
    if e.locked and e.icon then P.lock = P.lock or lock(P.pic, 44, 44, 72) end
    if P.lock then P.lock.show(e.locked and true or false) end
    local y = Y + (e.icon and 194 or 34)
    P.name.move(nil, y) P.name.fit(e.head and "" or e.label or "", PW - 60)
    P.l1.show(e.label ~= nil and not e.head) P.l1.move(nil, y + 52)
    local n = e.facts and min(6, #e.facts) or 0
    P.info.move(nil, y + 66)
    P.info.fit(e.head and "" or e.detail or "", PW - 60, Y + PH - 196 - (y + 66) - n * 30)
    for i = 1, max(n, #P.facts) do
      local f = P.facts[i]
      if not f then f = {U.text(g, "", {x = P.x + 34, size = 20, font = "regular", color = SOFT, outline = 0}), U.text(g, "", {x = P.x + PW - 34, size = 20, font = "regular", align = "right", outline = 0})} P.facts[i] = f end
      local t = i <= n and e.facts[i] or {"", ""}
      local fy = Y + PH - 192 - (n - i + 1) * 30
      f[1].move(nil, fy) f[2].move(nil, fy) f[2].fit(tostring(t[2] or ""), 200) local a = f[2].measure() f[1].fit(tostring(t[1]), PW - 80 - a) f[2].color(t[3] or U.WHITE)
    end
    -- bottom: price or state, and what the buttons do
    local s, col, why = "", U.WHITE, ""
    if e.locked then why = type(e.locked) == "string" and e.locked or "Locked" col = {.9, .42, .12}
    elseif e.price and not e.owned then s = money.text(e.price) col = money.get() >= e.price and {.314, .543, .084} or RED
    elseif e.worn then s, col = e.worn == true and "In use" or e.worn, {.45, .85, .15}
    elseif e.owned then s, col = e.owned == true and "Owned" or e.owned, {.75, .78, .82}
    elseif e.note then s, col = e.note, e.note_color or GOLD end
    P.state.fit(s, PW - 60) P.state.color(col) P.why.fit(why, PW - 60, 110) P.why.color(col)
    for _, k in ipairs({"b1", "b2"}) do if P[k] then P[k].remove() P[k] = nil end end
    local w1, w2 = words(e), e.alt and not e.locked and (e.alt_action or "More") or nil
    local function button(k, what, word, bx, room)
      local q = U.group({x = bx, y = Y + PH - 82, w = room, h = 50}, g)
      sign(q, what, 0, 2)
      local t = U.text(q, "", {x = 54, y = 7, size = 26, font = "regular", outline = 0}) t.fit(word, room - 56)
      q.room = room P[k] = q
      return (t.measure()) + 54
    end
    if w1 and w2 then button("b1", "pick", w1, P.x + 32, PW / 2 - 36) button("b2", "alt", w2, P.x + PW / 2 + 12, PW / 2 - 36)
    elseif w1 or w2 then local w = button("b1", w1 and "pick" or "alt", w1 or w2, P.x + 60, PW - 120) P.b1.move(P.cx - w / 2) end
  end

  ---------------------------------------------------------------- Exit, scroll bar
  local E = {x = X + W / 2 - 128, y = Y + H - 98, w = 256, h = 68}
  U.box(g, {x = E.x, y = E.y, w = E.w, h = E.h, radius = 18, color = {.018, .150, .048}})
  E.hot = U.box(g, {x = E.x, y = E.y, w = E.w, h = E.h, radius = 18, color = {.03, .26, .08}, edge = HOT, line = 5})
  U.text(g, o.exit or "Exit", {x = E.x + 128, y = E.y + 15, size = 28, font = "regular", align = "center", outline = 0})
  if I.device() == "gamepad" then                                                  -- which button does what
    sign(g, "exit", E.x + 14, E.y + 11)
    if tabs[2] then for i, n in ipairs({"LB", "RB"}) do
      local c = i == 1 and tabs[1] or tabs[#tabs]
      local x = i == 1 and c.x - 62 or c.x + c.w + 10
      if x > X + 8 and x + 52 < X + W - 8 then
        U.box(g, {x = x, y = c.y + 8, w = 52, h = 34, radius = 12, color = {.75, .75, .75}, edge = {.2, .2, .2}, line = 3})
        U.text(g, select(2, I.device()) == "playstation" and (i == 1 and "L1" or "R1") or n, {x = x + 26, y = c.y + 11, size = 19, color = {.02, .02, .02}, outline = 0, align = "center"})
      end
    end end
  end
  local bar
  local function draw_bar()
    local rows, seen = math.ceil(#m.items / COLS), ROWS
    if rows <= seen then if bar then bar.back.show(false) bar.knob.show(false) end return end
    local h = ROWS * CH - 14
    if not bar then
      bar = {back = U.box(g, {x = X + W - 25, y = Y + TOP, w = 10, h = h, radius = 5, color = {0, 0, 0, .55}}), knob = U.box(g, {x = X + W - 25, y = Y + TOP, w = 10, h = 40, radius = 5, color = {.55, .58, .62}})}
    end
    bar.back.show(true) bar.knob.show(true)
    bar.knob.size(10, h * seen / rows) bar.knob.move(nil, Y + TOP + h * ((m.top - 1) / COLS) / rows)
  end

  ---------------------------------------------------------------- what is on show
  local function load_items()
    local src = o.tabs and o.tabs[m.tab].items or o.items
    if type(src) == "function" then src = B.guard(m, "menu items", src, m) or {} end
    m.items = src or {}
  end
  function m.item() return m.items[m.at] end
  function m.draw()
    m.at = max(1, min(#m.items, m.at))
    if m.items[m.at] and m.items[m.at].head then local i = m.at while m.items[i] and m.items[i].head do i = i + 1 end if m.items[i] then m.at = i end end
    local row, first = floor((m.at - 1) / COLS), floor((m.top - 1) / COLS)
    if row < first then first = row elseif row > first + ROWS - 1 then first = row - ROWS + 1 end
    first = max(0, min(first, math.ceil(#m.items / COLS) - ROWS))
    if first == row and row > 0 and not grid and m.items[m.at - 1] and m.items[m.at - 1].head then first = row - 1 end -- show the heading too
    m.top = first * COLS + 1
    for i = 1, ROWS * COLS do
      local e = m.items[m.top + i - 1]
      if e and not cells[i] then cells[i] = new_cell(i) end
      local c = cells[i]
      if c then
        c.g.show(e ~= nil)
        if e then
          local hot = m.top + i - 1 == m.at and not m.on_exit
          if c.e ~= e or c.hot ~= hot or m.fresh then draw_cell(c, e, hot) c.e, c.hot = e, hot end
        end
      end
    end
    m.fresh = nil
    for i, t in ipairs(tabs) do t.hot.show(i == m.tab) t.cold.show(i ~= m.tab) t.name.color(i == m.tab and U.WHITE or SOFT) end
    E.hot.show(m.on_exit or false)
    draw_bar()
    if P and (P.e ~= m.items[m.at] or P.stale) then P.e, P.stale = m.items[m.at], nil draw_panel(P.e) end
  end
  function m.refresh(items, text)
    if not m.open then return end
    if items then if o.tabs then o.tabs[m.tab].items = items else o.items = items end end
    if text then line(text) end
    load_items()
    m.fresh = true
    if P then P.stale = true end
    show_money() m.draw()
  end
  function m.set_tab(i)
    if not o.tabs then return end
    m.tab, m.at, m.top, m.on_exit = (i - 1) % #o.tabs + 1, 1, 1, false
    if o.tabbed then B.guard(m, "menu tab", o.tabbed, m) end
    m.refresh()
  end
  local said = 0
  function m.say(t, color) -- a short message where the player is looking; goes away by itself
    said = 2.2
    if P then P.state.set("") P.why.fit(t, PW - 60, 90) P.why.color(color or U.RED) P.why.move(P.cx + 10) U.tween(P.why, {x = P.cx, ease = "back"}, .25)
    else m.text.fit(t, 1300) m.text.color(color or U.RED) m.text.move(970) U.tween(m.text, {x = 960, ease = "back"}, .25) end
  end
  function m.close()
    if not m.open then return end
    m.open = false
    m.grab.off() g.remove() m.dark.remove()
    local back = m.parent and m.parent.open and m.parent or nil
    if m.paused and not (back and back.paused) then GS:SetGamePaused(UEHelpers.GetPlayer(), false) end
    U.open_menu = back
    if back then back.g.show(true) back.dark.show(true) back.refresh() else hud(true) end
    if o.close then B.guard(m, "menu close", o.close) end
  end

  ---------------------------------------------------------------- choosing
  local function done() if m.open and U.open_menu == m then m.refresh() end end
  function m.pick()
    if m.on_exit then U.sound("back") m.close() return end
    local e = m.items[m.at]
    if not e or e.head then return end
    if e.off or e.locked then U.sound("fail") if e.locked or e.why then m.say(type(e.locked) == "string" and e.locked or e.why or "Locked", {.9, .42, .12}) end return end
    if e.price and not e.owned then
      if money.get() < e.price then U.sound("fail") m.say("You need " .. money.text(e.price - money.get()) .. " more", U.RED) return end
      if e.buy then
        if not money.spend(e.price) then U.sound("fail") return end
        U.sound(e.price >= 10000 and "bigmoney" or "money")
        B.guard(m, "menu buy", e.buy, e, m) done()
        require("zcore.save").now()                              -- the game saves the money at once: what it bought must be on disk as well
        return
      end
    end
    if e.pick then U.sound("confirm") B.guard(m, "menu pick", e.pick, e, m) done()
    elseif e.turn then U.sound("click") B.guard(m, "menu turn", e.turn, e, m, 1) done() end
  end
  local function alt()
    local e = m.items[m.at]
    if e and e.alt and not e.locked and not m.on_exit then U.sound("click") B.guard(m, "menu alt", e.alt, e, m) done() return true end
  end
  local function turn(d, v)
    local e = m.items[m.at]
    if e and e.turn and not e.off and not e.locked then U.sound("click", .7) B.guard(m, "menu turn", e.turn, e, m, d, v) done() return true end
  end
  local function select(i)
    if i ~= m.at or m.on_exit then m.at, m.on_exit = i, false U.sound("hover", .6) m.draw() end
  end
  local function go(d) -- d = how many items further; the Exit button comes after the last row
    local n = #m.items
    if n == 0 then m.on_exit = true m.draw() return end
    if m.on_exit then m.on_exit = false m.at = d > 0 and 1 or n U.sound("hover", .6) m.draw() return end
    local i = m.at + d
    while m.items[i] and m.items[i].head do i = i + (d > 0 and 1 or -1) end
    if grid and abs(d) > 1 then
      if i > n then if floor((n - 1) / COLS) > floor((m.at - 1) / COLS) then i = n else m.on_exit = true U.sound("hover", .6) m.draw() return end
      elseif i < 1 then return end
    elseif i > n then i = grid and n or 1 elseif i < 1 then i = grid and 1 or n end
    while m.items[i] and m.items[i].head do i = i % n + 1 end
    select(i)
  end
  local function scroll(d)
    if not grid then go(d) return end
    local i = m.at + d * COLS
    if i >= 1 and i <= #m.items then select(i) end
  end

  local function inside(c, x, y) return x >= c.x and x < c.x + c.w and y >= c.y and y < c.y + c.h end
  local function under(x, y)
    if inside(E, x, y) then return "exit" end
    for i, t in ipairs(tabs) do if inside(t, x, y) then return "tab", i end end
    for i = 1, ROWS * COLS do local c = cells[i] if c and m.items[m.top + i - 1] and inside(c, x, y) then return "cell", m.top + i - 1, c end end
    if P and P.b1 and y > Y + PH - 86 and y < Y + PH - 26 then
      if P.b2 and x >= P.b2.x and x < P.b2.x + P.b2.room then return "alt" end
      if x >= P.x + 20 and x < P.x + PW - 20 and (not P.b2 or x < P.b2.x) then return "pick" end
    end
  end
  local mx, my
  function m.step(dt) -- hovering selects, but only when the mouse really moved
    local x, y = mouse()
    if mx and (abs(x - mx) > 1 or abs(y - my) > 1) and I.device() ~= "gamepad" then
      local what, i = under(x, y)
      if what == "cell" and not m.items[i].head then select(i)
      elseif what == "exit" and not m.on_exit then m.on_exit = true U.sound("hover", .6) m.draw()
      elseif what ~= "exit" and m.on_exit then m.on_exit = false m.draw() end
    end
    mx, my = x, y
    if said > 0 then said = said - (dt or .02) if said <= 0 then if P then P.stale = true m.draw() else line(m.line) end end end
    if o.step then B.guard(m, "menu step", o.step, m, dt) end
  end
  local function click()
    local what, i, c = under(mouse())
    if what == "exit" then U.sound("back") m.close()
    elseif what == "tab" then U.sound("next") m.set_tab(i)
    elseif what == "pick" then m.pick()
    elseif what == "alt" then alt()
    elseif what == "cell" and not m.items[i].head then
      m.on_exit = false m.at = i m.draw()
      local e = m.items[i]
      if e.value and e.turn then
        local v = (mouse() - (c.x + c.w - NOTE)) / (NOTE - 28)
        if v > -.12 then turn(0, max(0, min(1, v))) end
      elseif e.turn and not e.pick and e.on == nil then turn((mouse()) > c.x + c.w - NOTE / 2 and 1 or -1)
      else m.pick() end
    end
  end
  m.grab = I.grab(function(k)
    if k == "Up" or k == "W" or k == "Gamepad_DPad_Up" or k == "Gamepad_LeftStick_Up" then go(-COLS)
    elseif k == "Down" or k == "S" or k == "Gamepad_DPad_Down" or k == "Gamepad_LeftStick_Down" then go(COLS)
    elseif k == "MouseScrollUp" then scroll(-1) elseif k == "MouseScrollDown" then scroll(1)
    elseif k == "E" and os.clock() - born < .4 then        -- E opens a stand and E picks: a double tap must not buy something
    elseif os.clock() - born < (o.settle or 0) then        -- a menu that pops up in the middle of the shooting must not take the next shot as an answer
    elseif k == "Enter" or k == "SpaceBar" or k == "E" or k == "Gamepad_FaceButton_Bottom" then m.pick()
    elseif k == "LeftMouseButton" then click()
    elseif k == "Escape" or k == "BackSpace" or k == "RightMouseButton" or k == "Gamepad_FaceButton_Right" then
      if not (o.back and B.guard(m, "menu back", o.back, m)) then U.sound("back") m.close() end
    elseif (k == "R" or k == "Gamepad_FaceButton_Left") and alt() then
    elseif o.tabs and (k == "Tab" or k == "Gamepad_RightShoulder") then U.sound("next") m.set_tab(m.tab + 1)
    elseif o.tabs and (k == "Q" or k == "Gamepad_LeftShoulder") then U.sound("next") m.set_tab(m.tab - 1)
    else
      local d = (k == "Left" or k == "A" or k == "Gamepad_DPad_Left" or k == "Gamepad_LeftStick_Left") and -1
        or (k == "Right" or k == "D" or k == "Gamepad_DPad_Right" or k == "Gamepad_LeftStick_Right") and 1
      if d and grid then go(d) elseif d and turn(d) then elseif o.key then o.key(k, m) end
    end
  end)
  local stop = o.pause and B.alone()               -- never freeze the game of a second player
  m.paused = stop or m.parent and m.parent.paused
  if stop then GS:SetGamePaused(UEHelpers.GetPlayer(), true) end
  U.open_menu = m
  m.refresh()
  g.alpha(0) U.tween(g, {alpha = 1}, .15)
  return m
end
return M
