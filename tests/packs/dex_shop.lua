-- The shop with all fifteen: every panel is looked at, so that no text runs into another.
--   python tools/ztest.py run tests/packs/dex_shop.lua --mode hidden --start town --timeout 300
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
local m
dex_start()
wait(3)
step(function()
  equal(#zcore.dex.order, 15, "all fifteen are on the table")
  zcore.dex.S.own = {} zcore.money.add(1000000)
  m = zcore.dex.open()
  equal(#m.items, 15, "and in the menu")
end)
local ids = {"chrono","gravity","catfish","saturn","satellite","trapdoor","shrink","chicken","penguin","pinball","pause","compactor","sun","ufo","hand"}
for i, id in ipairs(ids) do
  step(function() m.at = i m.draw() end)
  wait(.4)
  shot("shop_" .. i .. "_" .. id)
end
step(function() check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors)) end)
