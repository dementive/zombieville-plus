-- Area 52, step B in pictures: the details from the normal camera, and the opening flight. --mode hidden --start mission --timeout 300
local maps, F, S
local function put(q, z) player():K2_SetActorLocation({X = q.X, Y = q.Y, Z = z or 75}, false, {}, true) end
step(function() local l = zc_load({"area52"}) check(next(l.failed) == nil, "pack loads") maps, F = zcore.maps, zcore.area52 end)
wait_for(function() return bus.in_mission end, 8, "mission")
step(function() zc_quiet(true) zc_guns(false) hud(false) maps.build("area52") end)
wait_for(function() return maps.live and maps.live.ready end, 90, "map")
step(function() S = F.state F.auto = false maps.enter(1) god(true) S.calm = 999 end) wait(2)
for _, v in ipairs{{"arrive", 7.3, 11.25}, {"fire", 4.0, 11.6}, {"kitchen", 5.6, 12.9}, {"board", 4.0, 6.1}, {"loo", 2.4, 12.3}, {"gun_right", 11.0, 9.0}, {"gun_north", 6.9, 4.7}, {"burnt_north", 7.0, 5.9}, {"burnt_left", 3.6, 7.6}, {"guts_back", 12.7, 3.5}, {"guts_front", 12.5, 6.1}, {"terrace", 14.8, 11.1}, {"pole", 12.9, 9.6}, {"rays", 9.6, 9.4}} do
  step(function() put(maps.at(v[2], v[3])) end) wait(1.2) step(function() hud(false) end) shot(v[1])
end
local function from(name, c, r, o) step(function() look(maps.at(c, r), o) hud(false) end) wait(.7) shot(name) end
from("look_camp", 3.9, 11.2, {dist = 1900, pitch = 30, yaw = 20, fov = 55}) from("look_guts_back", 12.0, 2.9, {dist = 1700, pitch = 28, yaw = 35, fov = 55}) from("look_guts_front", 12.9, 6.0, {dist = 1700, pitch = 30, yaw = 150, fov = 55})
from("look_terrace", 14.8, 10.3, {dist = 1700, pitch = 25, yaw = -15, fov = 55}) from("look_crater", 7.4, 8.2, {dist = 3300, pitch = 32, yaw = -25, fov = 55}) from("look_board", 3.8, 5.6, {dist = 1500, pitch = 25, yaw = 10, fov = 55}) from("look_kitchen", 5.8, 12.3, {dist = 1500, pitch = 25, yaw = -10, fov = 55})
from("above", 9, 7.5, {dist = 8200, pitch = 80, yaw = 0, fov = 60}) from("wide", 8.6, 7.6, {dist = 5200, pitch = 48, yaw = 0, fov = 55}) from("wide_low", 8.6, 7.6, {dist = 4700, pitch = 22, yaw = 28, fov = 58})
step(function() look_normal() local e = {} for k, v in pairs(bus.errors) do e[#e+1] = k .. " x" .. v end equal(#e, 0, "no errors: " .. table.concat(e, " | ")) end)
