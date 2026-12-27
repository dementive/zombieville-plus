def lava():
    t = load("T_ZombieSlow_MainTex"); skin = region(t, .25, .50); cloth = region(t, .52, .72)
    out = tint(t, skin, (.30, .10, .08), 1.6); out = tint(out, cloth, (.16, .13, .13), 1.8)
    c = cracks(t.shape, 11, .10, 3); hot = np.stack([np.ones_like(c), .25 + .6 * c, .05 + .3 * c ** 3], -1)
    m = (c * (skin | cloth))[..., None]; return out * (1 - m) + hot * m * 1.2

def candy():
    t = load("T_Zombie_MainTex"); skin = region(t, .17, .45); shirt = region(t, .08, .165); jeans = region(t, .52, .70)
    out = tint(t, skin, (1.0, .45, .75), 2.0); s = stripes(t.shape, 26)
    out = np.where(shirt[..., None], tint(t, shirt, (1, 1, 1), 3.2) * mix(np.ones_like(t), (.95, .08, .15), s), out)
    return tint(out, jeans, (.35, .95, .85), 3.0)

def galaxy():
    t = load("T_ZombieFast_MainTex"); body = t.max(-1) > .04; n = noise(t.shape, 5, 7); lum = t.mean(-1, keepdims=True)
    neb = mix(np.zeros_like(t) + (.05, .03, .16), (.45, .12, .75), np.clip(n * 2 - .6, 0, 1)); neb = mix(neb, (.1, .7, .95), np.clip(noise(t.shape, 6, 9) * 3 - 1.7, 0, 1))
    stars = np.random.default_rng(1).random(t.shape[:2]) > .9975
    out = np.where(body[..., None], neb * (.6 + 2.2 * lum), t); out[stars & body] = 1; return out

def gold():
    t = load("T_ZombieBoomer_MainTex"); body = t.max(-1) > .04; l = t.mean(-1); l = l / np.percentile(l[body], 97)
    g = np.stack([.25 + 1.0 * l, .13 + .78 * l, .02 + .28 * l ** 2], -1); g += (noise(t.shape, 40, 2, 2) > .72)[..., None] * .25
    return np.where(body[..., None], g, t)

SKINS = {"lava": lava, "candy": candy, "galaxy": galaxy, "gold": gold}
