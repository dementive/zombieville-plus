-- zcore: the shared library. local zcore = require("zcore")  then zcore.zombies, zcore.fx, ... (loaded on first use).
--   bus       events and timers            hooks     listen to game functions
--   zombies   custom zombie types          creatures original animated bodies
--   assets    textures, models             fx        particles
--   save      settings and progress        packs     content packs
--   ui        messages, bars, menus        input     controls
--   camera    zoom, turn, shake            armor     armor and gear for the player
--   missions  jobs and challenges         maps      new places to fight in
--   stands    shops and boards in town    money     the player's cash
-- Everything runs in ONE Lua state (one mod), so all packs share these tables.
local Z = {version = 1}
setmetatable(Z, {__index = function(t, k)
  local ok, m = pcall(require, "zcore." .. k)
  if not ok then error("zcore has no module '" .. tostring(k) .. "': " .. tostring(m), 2) end
  rawset(t, k, m)
  return m
end})
-- start(): begin running. Safe to call more than once.
function Z.start() Z.bus.start() Z.creatures.install() Z.fx.install() Z.zombies.install() Z.input.install() Z.ui.install() Z.camera.install() Z.stands.install() Z.maps.install() end
-- stop(): take everything back out, so changed files can be loaded into a running game (tests/zc.lua does this).
function Z.stop()
  if rawget(Z, "zombies") then Z.zombies.clear() end
  if rawget(Z, "fx") then Z.fx.clear() end
  if rawget(Z, "camera") then Z.camera.clear() end
  if rawget(Z, "maps") then Z.maps.clear() end
  if rawget(Z, "stands") then Z.stands.clear() end
  if rawget(Z, "ui") then Z.ui.clear() end
  if rawget(Z, "hooks") then Z.hooks.clear() end
  if rawget(Z, "bus") then Z.bus.stop() end
end
return Z
