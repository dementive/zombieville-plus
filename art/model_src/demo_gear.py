# Crown and horns for the game's zombies, fitted to each body type.
def crown(b):
    base = b.eyes() + .12; c = b.center                    # just above the eyes, around whatever is up there
    low = b.wrap(base, base + .12, gap=.004)
    grow = lambda p, r, z: Vector((c.x + (p.x - c.x) * r, c.y + (p.y - c.y) * r, z))
    paint(band(low, [grow(p, 1.03, base + .12) for p in low], .028), "gold", (.50, .33, .07))
    for z in (base + .005, base + .115):
        paint(tube([*[grow(p, 1.065, z) for p in low], grow(low[0], 1.065, z)], [.016] * 25, 6, False), "gold", (.34, .20, .05))
    for i in range(0, 24, 3):
        p = grow(low[i], 1.055, base + .10); q = grow(low[i], 1.12, base + (.27 if i % 2 else .23))
        paint(tube([p, q], [.062, .006], 6), "gold", (.50, .33, .07))
        paint(ball(.021, q), "silver", STUFF.silver)
        g = grow(low[i], 1.085, base + .06)
        paint(ball(.026, g), "gel", (.62, .05, .10) if i % 2 else (.10, .22, .60))

def horns(b):
    eye = b.eyes()
    for side in (1, -1):
        p, n = b.surface(side * 78, eye + .10, 28)        # a real point on the upper side of the skull
        out = Vector((.05, side, .25)).normalized(); pts, rad = [p - n * .10], [.105]
        d, q, r = (n + out).normalized(), p.copy(), .102
        for k in range(9):
            pts.append(q.copy()); rad.append(r); q = q + d * .072; d = (d + Vector((.05, -side * .07, .24))).normalized(); r *= .82
        for o in (paint(tube(pts[:7], rad[:7], 10), "bone", (.42, .37, .26)), paint(tube(pts[6:], rad[6:], 10), "bone", (.24, .13, .09)),
                  paint(ring(.098, .026, p + n * .005, n.to_track_quat('Z', 'Y').to_euler(), 14, 6), "skin", (.36, .30, .16))):
            o["stuck"] = True                              # they grow out of the skull

FITTED = {"crown": crown, "horns": horns}
