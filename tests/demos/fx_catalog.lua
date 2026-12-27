-- fx_batch(first): show 12 of the game's particle systems at once on the studio stage, labelled. Town + studio needed.
local NFL = StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary")
fx_list = fx_list or (function() local t = {} for _, s in ipairs(FindAllOf("NiagaraSystem")) do t[#t+1] = {n = s:GetFName():ToString(), s = s} end
  table.sort(t, function(a, b) return a.n < b.n end) return t end)()
function fx_batch(first)
  for _, c in ipairs(fx_live or {}) do pcall(function() c:SetVisibility(false, true) end) pcall(function() c:SetPaused(true) end) pcall(function() c:K2_DestroyComponent(c) end) end
  for _, a in ipairs(fx_text or {}) do pcall(function() a:K2_DestroyActor() end) end
  fx_live, fx_text = {}, {}
  local m, names = stage_at(), {}
  for i = 0, 11 do
    local e = fx_list[first + i] if not e then break end
    local at = {X = m.X + (1 - math.floor(i / 4)) * 400, Y = m.Y + (i % 4 - 1.5) * 380, Z = m.Z + 60}
    local c = NFL:SpawnSystemAtLocation(player(), e.s, at, {Pitch=0,Yaw=0,Roll=0}, {X=1,Y=1,Z=1}, false, true, 0, false)
    if c and c:IsValid() then
      pcall(function() c:SetVariableVec3(FName("User.ImpactPosition"), {X=at.X, Y=at.Y+150, Z=at.Z}) end)
      fx_live[#fx_live+1] = c
    end
    names[#names+1] = e.n
    pcall(function()
      local t = player():GetWorld():SpawnActor(StaticFindObject("/Script/Engine.TextRenderActor"), {X=at.X-120, Y=at.Y, Z=m.Z+14}, {Pitch=60,Yaw=180,Roll=0})
      t.TextRender:SetMobility(2) t.TextRender:K2_SetText(FText(e.n:sub(4))) t.TextRender:SetWorldSize(34) t.TextRender:SetHorizontalAlignment(1) t.TextRender:SetTextRenderColor({R=255,G=255,B=255,A=255})
      fx_text[#fx_text+1] = t end)
  end
  look({X=m.X, Y=m.Y, Z=m.Z+60}, {dist=1750, yaw=0, pitch=45, fov=62})
  return names
end
return #fx_list
