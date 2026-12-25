"""Revolve measured pottery, timber and lamp profiles inside the original asset bounds."""
from math import sin, cos, pi

PROFILES = {
    "prop_ceramic_jar": [(0,.52),(.04,.55),(.08,.54),(.32,.81),(.56,.97),(.67,1),(.79,.96),(.88,.76),(.90,.53),(.94,.52),(.96,.58),(1,.58),(1,.44),(.94,.43),(.81,.60),(.56,.84),(.15,.46),(.14,0)],
    "vase": [(0,.43),(.06,.44),(.1,.38),(.26,.7),(.42,.95),(.54,1),(.7,.85),(.84,.46),(.91,.42),(.95,.46),(.97,.56),(1,.54),(1,.42),(.87,.36),(.6,.86),(.18,.32),(.16,0)],
    "barrel": [(0,.81),(.04,.84),(.18,.917),(.46,.994),(.61,.989),(.92,.87),(1,.84),(1,.74),(.95,.74),(.95,0)],
    "prop_wash_basin": [(0,.72),(.07,.75),(.75,.90),(.94,.98),(1,.98),(1,.89),(.14,.68),(.14,0)],
    "lantern": [(0,.15),(.05,.17),(.06,.31),(.11,.32),(.135,.59),(.18,.77),(.28,.88),(.44,.99),(.58,1),(.72,.9),(.83,.77),(.88,.53),(.91,.43),(.95,.44),(.96,.24),(1,.19),(1,0)],
    "prop_grain_sack": [(0,.68),(.03,.79),(.13,.94),(.32,.99),(.53,.91),(.72,.79),(.82,.49),(.86,.24),(.91,.23),(.98,.43),(1,.34),(.95,.21),(.93,0)],
}


def make(o):
    key = o.name
    if key not in PROFILES:
        return False
    me = o.data
    mats = list(me.materials)
    vs, fs, paints = [], [], []
    def turn(profile, segments, slot, wobble=0):
        prev = None
        for k,(z,r) in enumerate(profile):
            row = []
            for i in range(segments if r else 1):
                a = 2*pi*i/segments
                rad = r * (1+wobble*(sin(a*7+2*z)+.6*sin(5*a-z)))
                row.append(len(vs))
                vs.append((rad*cos(a),rad*sin(a),z))
            if prev:
                for i in range(segments):
                    j = (i+1)%segments
                    base = (prev[i],prev[j])
                    fs.append(base+((row[j],row[i]) if r else (row[0],)))
                    paints.append(slot(i,k) if callable(slot) else slot)
            elif r and z==0:
                fs.append(tuple(reversed(row)))
                paints.append(0)
            prev = row
    def band(z,r,t,mat):
        turn([(z-t,r-.05),(z-t,r),(z-t*.65,r+.014),(z+t*.65,r+.014),(z+t,r),(z+t,r-.05)],24,mat)
    def rib(a,profile,width,mat):
        start = len(vs)
        for j,(z,r) in enumerate(profile):
            for t in (-width,0,width):
                x = r+(.015 if t==0 else -.004)
                vs.append((x*cos(a+t),x*sin(a+t),z))
            if j:
                for k in (0,1):
                    p = start+(j-1)*3+k
                    fs.append((p,p+1,p+4,p+3))
                    paints.append(mat)
    p = PROFILES[key]
    if key == "lantern":
        turn(p,32,lambda i,k: 0 if 4<=k<=11 else 1+i%3)
        for i in range(16):
            rib(i*pi/8,p[3:13],.024,1)
        for z,r in [(.135,.59),(.88,.54)]:
            band(z,r,.013,5)
    elif key in ("barrel","prop_wash_basin"):
        turn(p,24,lambda i,k: i%2 if key=="barrel" else 0)
        for i in range(24):
            rib(i*pi/12,p[:7 if key=="barrel" else 5],.016,0)
        for z,r in ([(.16,.91),(.54,.98),(.88,.90)] if key=="barrel" else [(.15,.8),(.86,.966)]):
            band(z,r,.035,2)
    elif key == "prop_grain_sack":
        turn(p,32,0,.035)
        for j in range(3):
            band(.85+.023*j,.29,.012,1+j%2)
    else:
        turn(p,32,lambda i,k: int(k in [1,2,11,12]) if key=="vase" else 0)
        if key == "vase":
            for z,r in [(.7,.90),(.74,.80),(.91,.43)]:
                band(z,r,.012,2)
        else:
            for z in (.925,.946,.969):
                band(z,.583,.012,1)
            turn([(.977,.55),(.995,.52),(1,0)],24,2)
    me.clear_geometry()
    me.from_pydata(vs,[],fs)
    me.update()
    for face,slot in zip(me.polygons,paints):
        face.material_index = slot%len(mats)
        face.use_smooth = key in ("vase","prop_ceramic_jar","prop_grain_sack") and slot==0 and len(face.vertices)==4
    return True
