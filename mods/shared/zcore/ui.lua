-- zcore.ui: things on the screen, in the game's own font and look. Sizes and positions are in a 1920 x 1080 frame that
-- scales with the window. Everything disappears when a level loads; build it again on bus "town" or "mission".
--
-- Ready-made:
--   ui.toast("Armor found!", "Leather vest", {icon = path, color = ui.GOLD, seconds = 4})    slides in at the top
--   ui.banner("BOSS INCOMING", "The Lava King", {color = ui.RED})                              big, middle of the screen
--   ui.track("job1", "Pop 20 slimes", 3, 20)    objective list on the right; ui.untrack("job1", true) = finished
--   ui.boss("Lava King", 0.6)                   health bar at the top; ui.boss(nil) hides it
--   ui.pop(where, "250", {color=})              a small number floating up from a place in the world
--   ui.menu{title=, items = {...}}  a list, and  ui.shop{title=, items = {...}}  an icon grid with an info panel like the game's
--                                   Perks shop. Prices, owned, locked, tabs: all explained at the top of zcore/menu.lua
--   ui.sound("confirm")             the game's own menu sounds
-- Parts, for your own displays:
--   local g = ui.group{x=, y=, anchor="top"}    ui.box(g, {x=,y=,w=,h=,color=,edge=,radius=})
--   ui.text(g, "hi", {x=,y=,size=,color=,align="center",wrap=width,font="bold"})   ui.image(g, path, {x=,y=,w=,h=})
--   text parts: .fit(text, width [, height]) for texts that may be too long: smaller first, then cut off with "..."
--   every part: .set(text or fraction) .move(x,y) .size(w,h) .color(c) .alpha(0..1) .scale(s) .show(bool) .remove()
--   ui.tween(part, {x=, y=, alpha=, scale=}, seconds [, when_done])
-- anchor: where x,y are measured from: topleft top topright left center right bottomleft bottom bottomright.
local U = {parts = 0}
local B = require("zcore.bus")
local UEHelpers = require("UEHelpers")
U.WHITE, U.GOLD, U.ORANGE, U.RED = {1, 1, 1}, {1, .75, .12}, {1, .36, .03}, {.95, .08, .05}
U.GREEN, U.BLUE, U.PURPLE, U.GREY, U.INK = {.30, .80, .12}, {.18, .55, 1}, {.60, .16, .95}, {.45, .45, .48}, {.018, .018, .024}
local FONT = {bold = "/Game/Widgets/Fonts/Rowdies-Bold_Font.Rowdies-Bold_Font", regular = "/Game/Widgets/Fonts/Rowdies-Regular_Font.Rowdies-Regular_Font",
  light = "/Game/Widgets/Fonts/Rowdies-Light_Font.Rowdies-Light_Font"}
local AT = {topleft = {0, 0}, top = {.5, 0}, topright = {1, 0}, left = {0, .5}, center = {.5, .5}, right = {1, .5},
  bottomleft = {0, 1}, bottom = {.5, 1}, bottomright = {1, 1}}
local min, max, floor = math.min, math.max, math.floor

local function new(class, outer)
  U.parts = U.parts + 1
  return StaticConstructObject(StaticFindObject("/Script/UMG." .. class), outer, FName("zcui_" .. class .. "_" .. U.parts))
end
local function linear(c, a) return {R = c[1], G = c[2], B = c[3], A = a or c[4] or 1} end

local root, tree, canvas
local function ready()
  if root and root:IsValid() then return end
  root = new("UserWidget", UEHelpers.GetPlayerController())
  tree = new("WidgetTree", root)
  root.WidgetTree = tree
  canvas = new("CanvasPanel", tree)
  tree.RootWidget = canvas
  root:SetVisibility(3) -- seen, but never in the way of the mouse
  root:AddToViewport(40)
end

local function part(kind, w, parent, o)
  local p = {w = w, kind = kind, x = o.x or 0, y = o.y or 0, a = o.alpha or 1, s = 1, children = {}}
  local s = (parent and parent.w or canvas):AddChildToCanvas(w)
  p.slot = s
  local at = AT[o.anchor or (parent and "topleft" or "topleft")]
  if o.anchor then
    s:SetAnchors({Minimum = {X = at[1], Y = at[2]}, Maximum = {X = at[1], Y = at[2]}})
    s:SetAlignment({X = at[1], Y = at[2]})
  elseif o.align == "center" then s:SetAlignment({X = .5, Y = 0})
  elseif o.align == "right" then s:SetAlignment({X = 1, Y = 0}) end
  if o.middle then s:SetAlignment({X = .5, Y = .5}) end
  s:SetPosition({X = p.x, Y = p.y})
  if o.w then p.width, p.height = o.w, o.h or o.w s:SetSize({X = p.width, Y = p.height}) else s:SetAutoSize(true) end
  if o.z then s:SetZOrder(o.z) end
  if p.a ~= 1 then w:SetRenderOpacity(p.a) end
  function p.move(x, y) p.x, p.y = x or p.x, y or p.y if w:IsValid() then s:SetPosition({X = p.x, Y = p.y}) end end
  function p.size(a, b) p.width, p.height = a or p.width, b or p.height if w:IsValid() then s:SetSize({X = p.width, Y = p.height}) end end
  function p.alpha(a) p.a = a if w:IsValid() then w:SetRenderOpacity(a) end end
  function p.scale(k) p.s = k if w:IsValid() then w:SetRenderScale({X = k, Y = k}) end end
  function p.show(on) if w:IsValid() then w:SetVisibility(on and 3 or 1) end end
  function p.remove() p.gone = true if w:IsValid() then w:RemoveFromParent() end end
  function p.ok() return not p.gone and w:IsValid() end
  return p
end

function U.group(o, parent) ready() o = o or {} return part("group", new("CanvasPanel", tree), parent, o) end

function U.box(parent, o)
  ready()
  local w = new("Image", tree)
  local b = w.Brush
  b.DrawAs = 4 -- rounded box
  b.TintColor.SpecifiedColor = linear(o.color or U.INK, o.color and o.color[4] or (o.color and 1 or .86))
  local r, l = o.radius or 14, b.OutlineSettings
  l.RoundingType = 0
  l.CornerRadii = {X = r, Y = r, Z = r, W = r}
  l.Width = o.edge and (o.line or 4) or 0
  if o.edge then l.Color.SpecifiedColor = linear(o.edge) end
  local p = part("box", w, parent, o)
  function p.color(c) w:SetBrushTintColor({SpecifiedColor = linear(c), ColorUseRule = 0}) end
  function p.edge(c) if w:IsValid() then w.Brush.OutlineSettings.Color.SpecifiedColor = linear(c) w:SetBrush(w.Brush) end end
  return p
end

function U.text(parent, text, o)
  ready()
  o = o or {}
  local w = new("TextBlock", tree)
  local f = w.Font
  f.FontObject = StaticFindObject(FONT[o.font or "bold"])
  f.TypefaceFontName = FName("Default")
  f.Size = o.size or 26
  f.OutlineSettings.OutlineSize = o.outline or max(2, floor((o.size or 26) / 9))
  f.OutlineSettings.OutlineColor = {R = 0, G = 0, B = 0, A = 1}
  w.ColorAndOpacity.SpecifiedColor = linear(o.color or U.WHITE)
  w.ShadowColorAndOpacity = {R = 0, G = 0, B = 0, A = 0}
  w:SetText(FText(tostring(text)))
  if o.wrap then w.WrapTextAt = o.wrap end
  if o.align then w.Justification = ({left = 0, center = 1, right = 2})[o.align] end
  local p = part("text", w, parent, o)
  p.text, p.full = tostring(text), o.size or 26
  p.now = p.full
  function p.font(size) if size ~= p.now and w:IsValid() then p.now = size local f = w.Font f.Size = size w:SetFont(f) end end
  function p.measure() if not w:IsValid() then return 0, 0 end w:ForceLayoutPrepass() local d = w:GetDesiredSize() return d.X, d.Y end
  -- fit(text, width [, height]): show a text that may be too long: it gets smaller, down to 60%, and is then cut off with "...".
  -- For a text with wrap = width, give the height too: then it may fill that many lines.
  function p.fit(t, width, height)
    t = tostring(t)
    p.set(t) p.font(p.full)
    local function fits() local a, b = p.measure() return a <= width + 1 and (not height or b <= height + 1) end
    if fits() then return end
    local size, least = p.full, min(p.full, max(12, floor(p.full * .6)))
    if not o.wrap then local a = p.measure() size = max(least, floor(p.full * width / a)) p.font(size) if fits() then return end end
    while size > least do size = size - 1 p.font(size) if fits() then return end end
    local a, b = 0, #t                                                                -- longest beginning that still fits
    while b - a > 1 do
      local m = floor((a + b) / 2)
      local cut = m while cut > 0 and (t:byte(cut + 1) or 0) >= 128 and (t:byte(cut + 1) or 0) < 192 do cut = cut - 1 end
      p.set(t:sub(1, cut):gsub("[%s,.]+$", "") .. "...")
      if fits() then a = m else b = m end
    end
    local cut = a while cut > 0 and (t:byte(cut + 1) or 0) >= 128 and (t:byte(cut + 1) or 0) < 192 do cut = cut - 1 end
    p.set(t:sub(1, cut):gsub("[%s,.]+$", "") .. "...")
  end
  function p.set(t) t = tostring(t) if t ~= p.text and w:IsValid() then p.text = t w:SetText(FText(t)) end end
  function p.color(c) w:SetColorAndOpacity({SpecifiedColor = linear(c), ColorUseRule = 0}) end
  return p
end

-- a picture is the path of a file, the path of something in the game ("/Game/...", a texture or a material), or a texture object
function U.picture(pic)
  if type(pic) ~= "string" then return pic end
  if pic:sub(1, 6) == "/Game/" then local t = StaticFindObject(pic) if t and t:IsValid() then return t end error("the game has not loaded " .. pic) end
  return require("zcore.assets").texture(pic) or error("cannot read picture " .. pic)
end
function U.image(parent, pic, o)
  ready()
  o = o or {}
  local w = new("Image", tree)
  local tex = U.picture(pic)
  local function put(t) if t:GetClass():GetFName():ToString():find("Material") then w:SetBrushFromMaterial(t) else w:SetBrushFromTexture(t, false) end end
  put(tex)
  if o.color then w.ColorAndOpacity = linear(o.color) end
  o.w = o.w or 64
  local p = part("image", w, parent, o)
  p.keep = tex
  function p.color(c) w:SetColorAndOpacity(linear(c)) end
  function p.set(t) t = U.picture(t) if t ~= p.keep and w:IsValid() then p.keep = t put(t) end end
  return p
end

-- bar(parent, {x=,y=,w=,h=,color=}) -> part with .set(0..1)
function U.bar(parent, o)
  local g = U.group({x = o.x, y = o.y, w = o.w, h = o.h, anchor = o.anchor}, parent)
  local r = o.h / 2
  U.box(g, {w = o.w, h = o.h, color = {.05, .05, .06, .95}, edge = {0, 0, 0}, line = 3, radius = r})
  local pad = 4
  g.fill = U.box(g, {x = pad, y = pad, w = o.w - 2 * pad, h = o.h - 2 * pad, color = o.color or U.GREEN, radius = r - pad})
  function g.set(f) f = max(0, min(1, f)) g.value = f g.fill.show(f > .01) g.fill.size(max(o.h - 2 * pad, (o.w - 2 * pad) * f)) end
  g.set(o.value or 1)
  return g
end

---------------------------------------------------------------- movement
local tweens = {}
function U.tween(p, to, secs, done)
  tweens[#tweens+1] = {p = p, t = 0, secs = secs, done = done, to = to, from = {x = p.x, y = p.y, alpha = p.a, scale = p.s}, ease = to.ease}
end
local function step_tweens(dt)
  for i = #tweens, 1, -1 do
    local e = tweens[i]
    e.t = e.t + dt
    local k = e.secs > 0 and min(1, e.t / e.secs) or 1
    local f = 1 - (1 - k) ^ 3
    if e.ease == "back" then local q = k - 1 f = 1 + 2.7 * q ^ 3 + 1.7 * q ^ 2 end -- a little overshoot
    if not e.p.ok() then table.remove(tweens, i)
    else
      local function v(n) return e.from[n] + (e.to[n] - e.from[n]) * f end
      if e.to.x or e.to.y then e.p.move(e.to.x and v("x"), e.to.y and v("y")) end
      if e.to.rise then local x, y = U.screen(e.p.at) if x then e.p.move(x, y - e.to.rise * f) end end
      if e.to.alpha then e.p.alpha(max(0, min(1, v("alpha")))) end
      if e.to.scale then e.p.scale(v("scale")) end
      if k >= 1 then table.remove(tweens, i) if e.done then B.guard(e, "tween", e.done) end end
    end
  end
end

---------------------------------------------------------------- toasts and banners
local toasts, waiting = {}, {}
local boss                                             -- the boss's life bar while there is one: messages make room for it
local function top_of(i) return (boss and 132 or 90) + (i - 1) * 116 end
local later = {} -- real-time timers, so messages also go away while paused
local function after(s, fn) later[#later+1] = {left = s, fn = fn} end
local function show_toast(e)
  local o = e.o
  local g = U.group({x = 0, y = -130, w = 900, h = 104, anchor = "top", z = 60})
  local x, MOST = 28, 860
  if o.icon then U.image(g, o.icon, {x = 18, y = 14, w = 76, h = 76, color = o.tint, z = 1}) x = 112 end
  -- as wide as the words need; what is too long even for the widest box gets smaller, then "..."
  local a = U.text(g, "", {x = x, y = e.sub and 12 or 28, size = 30, color = o.color or U.GOLD, z = 1})
  a.fit(e.title, MOST - x - 30)
  local wide, b = a.measure(), nil
  if e.sub then b = U.text(g, "", {x = x, y = 58, size = 20, font = "regular", z = 1}) b.fit(e.sub, MOST - x - 30) wide = max(wide, (b.measure())) end
  local W = max(420, floor(x + wide + 32))
  g.size(W, 104)
  U.box(g, {w = W, h = 104, edge = o.color or U.ORANGE, radius = 20})
  g.title, g.sub, U.last_toast = a, b, g
  toasts[#toasts+1] = g
  U.tween(g, {y = top_of(#toasts), ease = "back"}, .35)
  after(o.seconds or 4, function()
    U.tween(g, {y = -130}, .3, function()
      g.remove()
      for i = #toasts, 1, -1 do if toasts[i] == g then table.remove(toasts, i) end end
      for i, t in ipairs(toasts) do U.tween(t, {y = top_of(i)}, .25) end
      if #waiting > 0 then show_toast(table.remove(waiting, 1)) end
    end)
  end)
end
function U.toast(title, sub, o)
  local e = {title = title, sub = sub, o = o or {}}
  if #toasts >= 3 then waiting[#waiting+1] = e else show_toast(e) end
end

function U.banner(title, sub, o)
  o = o or {}
  if U.current_banner and U.current_banner.ok() then U.current_banner.remove() end
  local g = U.group({y = -130, w = 1600, h = 260, anchor = "center", z = 70, alpha = 0})
  U.current_banner = g
  U.text(g, title, {x = 800, y = 20, size = o.size or 84, color = o.color or U.GOLD, align = "center", outline = 9})
  if sub then U.text(g, sub, {x = 800, y = 150, size = 36, align = "center", outline = 5}) end
  g.scale(1.6)
  U.tween(g, {alpha = 1, scale = 1, ease = "back"}, .3)
  after(o.seconds or 2.6, function() if g.ok() then U.tween(g, {alpha = 0, scale = .9}, .4, g.remove) end end)
  return g
end

---------------------------------------------------------------- objectives
local jobs, order = {}, {}
local function lay_out()
  for i, id in ipairs(order) do U.tween(jobs[id].g, {x = -26, y = 70 + (i - 1) * 78}, .25) end
end
function U.track(id, text, have, want)
  local j = jobs[id]
  if not j or not j.g.ok() then
    j = {g = U.group({x = 460, y = 70 + #order * 78, w = 430, h = 70, anchor = "topright", z = 30})}
    U.box(j.g, {w = 430, h = 70, radius = 14, edge = {.09, .09, .11}, line = 3})
    j.text = U.text(j.g, "", {x = 18, y = 9, size = 18, font = "regular"})
    j.num = U.text(j.g, "", {x = 412, y = 9, size = 18, color = U.GOLD, align = "right"})
    j.bar = U.bar(j.g, {x = 16, y = 42, w = 398, h = 17, color = U.ORANGE})
    if not jobs[id] then order[#order+1] = id end
    jobs[id] = j
    lay_out()
  end
  if #text > 29 then text = text:sub(1, 28) .. "..." end -- keep it short: about 29 letters fit
  j.text.set(text)
  j.num.set(want and (floor(min(have, want)) .. " / " .. want) or "")
  j.bar.show(want ~= nil)
  if want then j.bar.set(have / want) end
end
function U.untrack(id, finished)
  local j = jobs[id]
  if not j then return end
  jobs[id] = nil
  for i = #order, 1, -1 do if order[i] == id then table.remove(order, i) end end
  if finished and j.g.ok() then j.text.color(U.GREEN) j.bar.fill.color(U.GREEN) j.bar.set(1) end
  after(finished and 1.2 or 0, function() U.tween(j.g, {x = 480}, .3, j.g.remove) lay_out() end)
end

function U.boss(name, f)
  if not name then if boss then boss.g.remove() boss = nil end return end
  if not boss or not boss.g.ok() then
    boss = {g = U.group({y = 24, w = 760, h = 84, anchor = "top", z = 20})}
    boss.name = U.text(boss.g, name, {x = 380, y = 0, size = 30, color = U.GOLD, align = "center"})
    boss.bar = U.bar(boss.g, {x = 0, y = 46, w = 760, h = 30, color = U.RED})
    for i, t in ipairs(toasts) do U.tween(t, {y = top_of(i)}, .25) end
  end
  boss.name.set(name) boss.bar.set(f)
end

---------------------------------------------------------------- numbers in the world
local WL = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
local pops = {}
function U.screen(p) -- a world position -> x, y on our 1920x1080 frame, or nil when behind the camera
  local out = {}
  local pc = UEHelpers.GetPlayerController()
  local ok = WL:ProjectWorldLocationToWidgetPosition(pc, p, out, false)
  local v = out.ScreenPosition or out
  if not ok or not v.X then return nil end
  return v.X, v.Y
end
function U.pop(where, text, o)
  if #pops > 40 then return end
  o = o or {}
  local p = type(where) == "table" and where or where:K2_GetActorLocation()
  local at = {X = p.X, Y = p.Y, Z = p.Z + (o.up or 90)}
  local x, y = U.screen(at)
  if not x then return end
  if o.key then for i = #pops, 1, -1 do if pops[i].key == o.key then pops[i].remove() table.remove(pops, i) end end end     -- the newer words take the older ones' place
  local t = U.text(nil, text, {x = x, y = y, size = o.size or 24, color = o.color or U.GOLD, middle = true})
  t.key = o.key
  pops[#pops+1] = t
  t.at = at -- it belongs to a place in the world: when the camera moves, it stays there
  t.scale(.4)
  U.tween(t, {rise = 70, scale = 1}, o.seconds or .7, function() t.remove() for i = #pops, 1, -1 do if pops[i] == t then table.remove(pops, i) end end end)
end

---------------------------------------------------------------- sounds and menus
-- sound("confirm"): the game's own menu sounds: hover next click confirm back fail money bigmoney applause record
local GS = StaticFindObject("/Script/Engine.Default__GameplayStatics")
local SOUND = {hover = "Interface/Interface_Hover_Meta", next = "Interface/Interface_Next_Meta", click = "Interface/Interface_Clicky_Meta", confirm = "Interface/Interface_Confirm_Meta",
  back = "Interface/Interface_Back_Meta", fail = "Interface/Interface_Fail_Meta", money = "Money/Money_Medium_Meta", bigmoney = "Money/Money_Large_Meta", applause = "Applause/Applause_Meta", record = "Applause/NewRecord_Meta"}
function U.sound(name, volume)
  local p = "/Game/Sound/" .. (SOUND[name] or name)
  local s = StaticFindObject(p .. "." .. p:match("[^/]+$"))
  if s and s:IsValid() then GS:PlaySound2D(UEHelpers.GetPlayer(), s, volume or 1, 1, 0, nil, nil, true) end
end
function U.menu(o) return require("zcore.menu").open(o) end
function U.shop(o) o.grid = true return U.menu(o) end

function U.step(dt)
  for i = #later, 1, -1 do
    local e = later[i]
    e.left = e.left - dt
    if e.left <= 0 then table.remove(later, i) B.guard(e, "ui timer", e.fn) end
  end
  step_tweens(dt)
  if U.open_menu then U.open_menu.step(dt) end
end
function U.clear()
  if U.open_menu then U.open_menu.close() end
  if root and root:IsValid() then root:RemoveFromParent() end
  root, tweens, toasts, waiting, later, jobs, order, boss, pops = nil, {}, {}, {}, {}, {}, {}, nil, {}
end
function U.install()
  if U.installed then return end
  U.installed = true
  B.on("frame", U.step, "ui")
  B.on("level", function() U.open_menu = nil U.clear() end, "ui")
end
return U
