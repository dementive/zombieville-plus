"""Pack "jobs": a zombie wrapped in crepe paper (pinata) and one that forgot to leave (ghost).   sh tools/bl.sh skinkit art/recipes/jobs_skins.py"""
def jobs_pinata():
    t = load("T_Zombie_MainTex"); skin = region(t, .17, .45); shirt = region(t, .08, .165); jeans = region(t, .52, .70); body = skin | shirt | jeans
    h, w = t.shape[:2]; y = np.arange(h)[:, None] * np.ones((1, w)); x = np.arange(w)[None, :] * np.ones((h, 1)); n = 30; tooth = np.abs((x / w * 64) % 1 - .5) * 2      # a fringe of little paper teeth
    row = y / h * n + tooth * .35; band = np.floor(row).astype(int) % 5; fade = row - np.floor(row)
    C = np.array([(.62, .13, .30), (.62, .42, .10), (.12, .42, .46), (.40, .52, .14), (.36, .18, .50)], np.float32)[band]
    l = t.mean(-1, keepdims=True); l = l / np.percentile(l[body], 80); out = C * (.45 + .62 * np.clip(l, 0, 1.3)) * (.62 + .5 * fade[..., None])
    return np.where(body[..., None], out, t)
def jobs_ghost():
    t = load("T_ZombieFast_MainTex"); body = t.max(-1) > .04; l = t.mean(-1); l = l / np.percentile(l[body], 95); n = noise(t.shape, 5, 7)
    g = np.stack([.30 + .42 * l, .46 + .48 * l, .52 + .46 * l], -1) * (.75 + .4 * n[..., None]); return np.where(body[..., None], g, t)
SKINS = dict(jobs_pinata=jobs_pinata, jobs_ghost=jobs_ghost)
