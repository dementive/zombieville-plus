def crown():
    gold=(1,.78,.12); colour(cone(.34,.38,.20,(0,0,.10),n=16),gold); colour(ring(.35,.04,(0,0,.02)),(.85,.55,.05))
    for i in range(8):
        a=i*math.tau/8; x,y=.35*math.cos(a),.35*math.sin(a)
        colour(cone(.09,.0,.26,(x,y,.32),n=6),gold); colour(ball(.045,(x,y,.47)),(.9,.05,.15) if i%2 else (.1,.4,1))
def horns():
    for s in (-1,1):
        p,r,d=Vector((0,s*.28,.0)),.13,Vector((0,s*.9,.45))
        for k in range(7):
            q=d.to_track_quat('Z','Y').to_euler(); colour(cone(r,r*.8,.15,p,q,8),(.92,.86,.72) if k<4 else (.25,.12,.10)); p=p+d.normalized()*.115; d=d+Vector((.12,-s*.16,.35)); r*=.8
def spikeshell():
    colour(ball(.5,(0,0,0),(.75,1,1)),(.22,.24,.28))
    for i in range(26):
        z=1-2*(i+.5)/26; a=i*2.39996; d=Vector((math.sqrt(1-z*z)*math.cos(a),math.sqrt(1-z*z)*math.sin(a),z)); colour(cone(.10,0,.34,(d.x*.44,d.y*.58,d.z*.58),d.to_track_quat('Z','Y').to_euler(),6),(.85,.25,.08))
MODELS={"crown":crown,"horns":horns,"spikeshell":spikeshell}
