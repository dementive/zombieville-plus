-- fx_own(): every preset of our own particles at once on the stage, labelled.
fx = require("zcore.fx") fx.art = ZMOD .. "/art/fx" fx.start()
local names = {} for k in pairs(fx.presets) do names[#names+1] = k end table.sort(names)
function fx_own()
  local m = stage_at()
  look({X=m.X, Y=m.Y, Z=m.Z+60}, {dist=1750, yaw=0, pitch=45, fov=62})
  for i, n in ipairs(names) do i = i - 1
    local at = {X = m.X + (1 - math.floor(i / 4)) * 400, Y = m.Y + (i % 4 - 1.5) * 380, Z = m.Z + 60}
    fx.burst(at, {preset = n, floor = m.Z + 5})
    if not fx_labels then pcall(function()
      local t = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.TextRenderActor"), {X=at.X-120, Y=at.Y, Z=m.Z+14}, {Pitch=60,Yaw=180,Roll=0})
      t.TextRender:SetMobility(2) t.TextRender:K2_SetText(FText(n)) t.TextRender:SetWorldSize(34) t.TextRender:SetHorizontalAlignment(1) end) end
  end
  fx_labels = true return #fx.live
end
return fx_own()
