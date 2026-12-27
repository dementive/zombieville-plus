"""Pictures that write each texel's own address into the zombie's skin (Gray code, black and white, 9 bits across and 9 down, three bits per picture).
tests/packs/people_scan.lua photographs the bodies with them, so tools/peoplekit.py knows which spot of a texture sits where on the body.
  sh tools/bl.sh peoplecode        writes art/scans/people/code_0..5.png"""
import numpy as np, OpenImageIO as oiio
from pathlib import Path
out = Path(__file__).resolve().parent.parent / "art/scans/people"; out.mkdir(parents=True, exist_ok=True)
i = np.arange(1024) // 2; g = i ^ (i >> 1); X, Y = np.meshgrid(g, g); bits = [(X >> b) & 1 for b in range(9)] + [(Y >> b) & 1 for b in range(9)]
for k in range(6):
    px = np.dstack(bits[k * 3:k * 3 + 3] + [np.ones_like(X)]).astype("f4"); b = oiio.ImageBuf(oiio.ImageSpec(1024, 1024, 4, oiio.UINT8)); b.set_pixels(oiio.ROI(), px.copy()); b.write(str(out / f"code_{k}.png"))
print("CODE pictures written")
