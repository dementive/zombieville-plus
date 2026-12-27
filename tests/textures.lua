-- Texture helpers for test labs. Paths use forward slashes.
local krl = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")

-- load_png(path): a PNG/JPG on disk -> Texture2D, or nil.
function load_png(path)
  local t = krl:ImportFileAsTexture2D(player(), path)
  return t and t:IsValid() and t or nil
end

-- sharpen(tex): make the game load the full-detail version. Allow ~1s before exporting.
function sharpen(tex) tex:SetForceMipLevelsToBeResident(60, 0) tex.bForceMiplevelsToBeResident = true end

-- export_png(tex, folder, name): write any game texture to a PNG with correct brightness.
function export_png(tex, folder, name)
  local w, h = tex:Blueprint_GetSizeX(), tex:Blueprint_GetSizeY()
  local rt = krl:CreateRenderTarget2D(player(), w, h, 3, {R=0,G=0,B=0,A=1}, false, false)
  local canvas, size, ctx = {}, {}, {}
  krl:BeginDrawCanvasToRenderTarget(player(), rt, canvas, size, ctx)
  canvas.Canvas:K2_DrawTexture(tex, {X=0,Y=0}, {X=w,Y=h}, {X=0,Y=0}, {X=1,Y=1}, {R=1,G=1,B=1,A=1}, 0, 0, {X=0,Y=0})
  krl:EndDrawCanvasToRenderTarget(player(), ctx)
  krl:ExportRenderTarget(player(), rt, folder, name .. ".png")
  krl:ReleaseRenderTarget2D(rt)
  return {name = name, w = w, h = h}
end

function skin_of(z) return z.myDMI:K2_GetTextureParameterValue(FName("MainColor")) end
function set_skin(z, tex) z.myDMI:SetTextureParameterValue(FName("MainColor"), tex) end
return "textures loaded"
