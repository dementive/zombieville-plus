-- A shot's end must not take away a prop that the library has since handed to another shot.
--   python tools/ztest.py run tests/packs/dex_reuse.lua --mode null --start mission --timeout 150
assert(loadfile(ZMOD .. "/tests/dex_kit.lua", "t", _ENV))()
local first, second, got
dex_start()
step(function()
  local D = zcore.dex
  D.gun("reuse_test", {name = "t", price = 0, ammo = 1, base = "Pistol", model = "dex_chrono", icon = "dex_chrono", fire = function(run)
    run.tick = function() end
    local p = run.prop("dex_chrono", {at = run.at_})
    if first then second, got = run, p else first = run p.remove() end
  end})
  D.shoot(player(), "reuse_test")
end)
wait(.5)
step(function() zcore.dex.shoot(player(), "reuse_test") end)
wait(.5)
step(function()
  check(got and got.ok(), "the second shot has a prop")
  first.over()
end)
wait(.5)
step(function()
  check(got.ok(), "the first shot ending leaves it alone")
  second.over()
  check(not got.ok(), "its own shot ending takes it away")
  check(next(zcore.bus.errors) == nil, "no errors", next(zcore.bus.errors))
end)
