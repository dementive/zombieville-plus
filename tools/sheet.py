"""Stack images into one contact sheet:  sh tools/bl.sh sheet out.png a.png b.png ..."""
import sys, numpy as np, OpenImageIO as o
from pathlib import Path
a = [str(Path(x).resolve()) for x in sys.argv[sys.argv.index("--") + 1:]]
ims = [o.ImageBuf(x).get_pixels(o.FLOAT)[..., :3] for x in a[1:]]
w = max(i.shape[1] for i in ims)
p = np.concatenate([np.pad(i, ((0, 4), (0, w - i.shape[1]), (0, 0))) for i in ims]).astype("float32")
b = o.ImageBuf(o.ImageSpec(p.shape[1], p.shape[0], 3, o.UINT8)); b.set_pixels(o.ROI(), p); b.write(a[0]); print("SHEET", a[0], p.shape)
