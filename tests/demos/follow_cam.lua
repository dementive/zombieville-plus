-- Close camera that follows one creature or zombie from the side while it moves. Load after a scene is running.
hud(false)
local z for _, h in ipairs(C.live) do if h.d.name == (follow_name or "spider") then z = h.z break end end
if cam_loop then CancelDelayedAction(cam_loop) end
local yaw
cam_loop = LoopInGameThreadAfterFrames(1, function() pcall(function()
  local want = z:K2_GetActorRotation().Yaw + 180 + (follow_yaw or 50)
  yaw = yaw and yaw + ((want - yaw + 180) % 360 - 180) * 0.03 or want -- ease, so turns do not swing the picture
  look(z, {dist = follow_dist or 480, yaw = yaw, pitch = follow_pitch or 24, up = -10})
end) end)
return "following"
