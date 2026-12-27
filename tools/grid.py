"""Lay images out in a grid, shrunk to half size:  sh tools/bl.sh grid out.png COLUMNS a.png b.png ..."""
import sys, numpy as np, OpenImageIO as o
from pathlib import Path
a = sys.argv[sys.argv.index("--") + 1:]
missing = [x for x in a[2:] if not Path(x).exists()]
if missing: sys.exit("GRID: no such picture: " + ", ".join(missing))
cols, ims = int(a[1]), [o.ImageBuf(str(Path(x).resolve())).get_pixels(o.FLOAT)[..., :3] for x in a[2:]]
ims = [(i[:i.shape[0]//2*2, :i.shape[1]//2*2].reshape(i.shape[0]//2, 2, i.shape[1]//2, 2, 3)).mean((1, 3)) for i in ims]
h, w = max(i.shape[0] for i in ims), max(i.shape[1] for i in ims)
ims = [np.pad(i, ((0, h - i.shape[0]), (0, w - i.shape[1]), (0, 0))) for i in ims]
while len(ims) % cols: ims.append(np.zeros((h, w, 3)))
p = np.concatenate([np.concatenate(ims[k:k + cols], 1) for k in range(0, len(ims), cols)]).astype("float32")
b = o.ImageBuf(o.ImageSpec(p.shape[1], p.shape[0], 3, o.UINT8)); b.set_pixels(o.ROI(), p); b.write(str(Path(a[0]).resolve())); print("GRID", a[0], p.shape)
