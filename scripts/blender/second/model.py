"""Fit the native V4 skin and bind joints together; independently build layered clothing."""

import json
import os
import sys
from math import cos, pi, sin
from pathlib import Path

import bpy as B
import numpy as np
from mathutils import Vector

sys.path[:0] = [
    str(Path(__file__).parent.resolve()),
    str(Path(".agents/skills/blender-python-modeling/scripts").resolve()),
]
from gnm_body_rig import axes, make_body, make_rig
from gnm_triposg import islands
from profiles import P

w = Path(os.environ.get("RECAST_DIR", ".local/recast/v02")).resolve()
out = w / "models"
matched = w.name in ("v06","v07")
polished = matched or w.name in ("v04", "v05")
if matched:
    import likeness as fit
bespoke = polished or w.name == "v03"
if bespoke:
    from tailoring import CUT, assemble
    P = dict(P)
    P["trader"] = P["trader"]._replace(
        front=266, back=747, sole=1003, chin=184, shoulder=(100,230,50),
        cuff=(205,461,49), wrist=(212,464), waist=(453,123), hip=132,
        hem=(958,185), ankle=76,
    )
    P["embroiderer"] = P["embroiderer"]._replace(
        back=754, waist=(346,54), hip=82, hem=(939,164)
    )


def point(x, y, d=0):
    return Vector((x * unit, d * unit, (p.sole - y) * unit))


def project(v, back):
    x = v.x / unit
    y = p.sole - v.z / unit
    xx = (p.back - x) if back else (p.front + x)
    yy = int(np.clip(y, 0, 1023))
    u = int(np.clip(xx, 0, 1535))
    if alpha[yy, u] < 0.75:
        row = np.flatnonzero(alpha[yy] > 0.85)
        if len(row):
            xx = row[np.argmin(abs(row - xx))]
    if polished and y > p.neck and y < p.hem[0]:
        # Fade the sampling density near the painted silhouette, avoiding transparent rims.
        for direction in (-1, 1):
            xi = int(xx)
            if 12 < xi < 1523 and alpha[yy, xi+direction*10] < 0.75:
                for step in range(11):
                    if alpha[yy, xi+direction*step] < 0.75:
                        xx -= direction * (10-step) * 0.6
                        break
    return (xx / 1536, 1 - y / 1024)


def material(label, color=None):
    mat = B.data.materials.new(label)
    mat.use_nodes = True
    tree = mat.node_tree
    bs = tree.nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value = 0.86
    bs.inputs["Specular IOR Level"].default_value = 0.18
    if color:
        bs.inputs[0].default_value = (*color, 1)
    else:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tree.links.new(tex.outputs[0], bs.inputs[0])
    return mat


def skin():
    data = dict(np.load(w.parent / "body.npz"))
    src = axes(data["bind"])
    js = axes(data["joints"])
    new = js.copy()
    weights = data["weights"]
    shoulder = p.shoulder
    k = p.height / 1.71
    pelvis = p.sole * 0.509
    new[:6] = [
        point(0, y, d)
        for y, d in [
            (pelvis, 0),
            (0.91 * pelvis, 5),
            (0.80 * pelvis, 6),
            (0.67 * pelvis, 3),
            (p.neck + 23, 0),
            (p.chin - 22, -9),
        ]
    ]

    def head(arr):
        q = arr.copy()
        q[:, 0] = arr[:, 0] * (p.radius / 0.091) * unit
        q[:, 1] = (arr[:, 1] + 0.025) * k - 0.023 * k
        q[:, 2] = (
            p.sole
            - np.interp(
                arr[:, 2],
                [1.395, 1.48, 1.545, 1.605, 1.709],
                [p.neck + 23, p.chin, (p.chin + p.eye) * 0.5, p.eye, p.skull],
            )
        ) * unit
        return fit.sculpt(arr,q,k,name) if matched else q

    new[5:8] = head(js[5:8])
    mapped = np.zeros_like(src)

    # Basis changes follow the new segment axes. The mesh and skeleton share the same warp.
    def warp(x, i, j, r):
        u = Vector(js[j] - js[i])
        v = Vector(new[j] - new[i])
        rot = np.array(u.rotation_difference(v).to_matrix())
        t = ((x - js[i]) @ np.array(u))[:, None] / u.length_squared
        return new[i] + t * np.array(v) + (x - js[i] - t * np.array(u)) @ rot.T * r

    def segment(i, j, ids, r):
        mapped[:] += warp(src, i, j, r) * weights[ids].sum(0)[:, None]

    for i in range(4):
        segment(i, i + 1, [i], k * min(1.25, p.waist[1] / 84))
    segment(4, 5, [4], k * (.72 if matched and name in ("paper-artisan","embroiderer","scholar") else .83))
    mapped += head(src) * weights[5:8].sum(0)[:, None]
    for n, sg in enumerate((-1, 1)):
        s = 8 + n * 24
        leg = 56 + 4 * n
        t = 3 * n
        new[s] = point(15 * sg, shoulder[1] - 6)
        new[s + 1] = point(sg * shoulder[0], shoulder[1])
        new[s + 3] = point(sg * p.wrist[0], p.wrist[1], -9)
        new[s + 2] = (new[s + 1] + new[s + 3]) * 0.5 + np.array([sg * 0.003, 0.018, 0])
        # Align each finger marker with the same palm transformation.
        i = s + 3
        u = Vector(js[i + 9] - js[i])
        pitch = fit.LANDMARKS[name][-1] if matched else .34
        v = Vector((sg * pitch, -0.12, -1))
        rot = np.array(u.rotation_difference(v).to_matrix())

        def hand(x):
            h = (x - js[i]) @ rot.T * k * (0.78 + 0.12 * p.arm)
            if matched:
                h[:,0] *= 1.08
                h[:,2] *= 1.06 if name not in ("paper-artisan","embroiderer") else .98
            curve = np.clip(-h[:, 2] / k - 0.058, 0, 0.14)
            h[:, 0] -= sg * curve**2 * 2.3 * k
            h[:, 2] += curve**2 * 0.8 * k
            return new[i] + h

        new[i + 1 : i + 21] = hand(js[i + 1 : i + 21])
        mapped += hand(src) * weights[i : i + 21].sum(0)[:, None]
        new[leg] = point(sg * min(55, p.ankle), pelvis + 8)
        new[leg + 1] = point(sg * p.ankle * 0.89, p.sole - 243, -9)
        new[leg + 2] = point(sg * p.ankle, p.sole - 43, 18)
        new[leg + 3] = point(sg * (p.ankle + 2), p.sole - 12, -63)
        segment(s, s + 1, [s], k * 0.93)
        segment(s + 1, s + 2, [s + 1, 76 + t, 77 + t, 78 + t], k * p.arm)
        segment(s + 2, s + 3, [s + 2, 82 + t, 83 + t, 84 + t], k * p.arm)
        segment(leg, leg + 1, [leg, 64 + t, 65 + t, 66 + t], k * 0.89)
        segment(leg + 1, leg + 2, [leg + 1, 70 + t, 71 + t, 72 + t], k * 0.89)
        segment(leg + 2, leg + 3, [leg + 2, leg + 3], k * 0.9)
    # Add skull volume through the hairline and occiput, without a detached curtain.
    if name != "temple-keeper":
        t = np.clip((src[:, 2] - 1.58) / 0.07, 0, 1) * np.clip(
            (0.115 - abs(src[:, 0])) / 0.03, 0, 1
        )
        mapped[:, 0] *= 1 + t * 0.18
        mapped[:, 1] += t * np.clip((src[:, 1] + 0.02) / 0.04, 0, 1) * 0.018
    data["bind"] = mapped[:, [0, 2, 1]] * [1, 1, -1]
    data["joints"] = new[:, [0, 2, 1]] * [1, 1, -1]
    body = make_body(data)
    rig, names = make_rig(data, body)
    rig.show_in_front = False
    mesh = body.data
    mesh.materials.append(paint)
    mesh.materials.append(flesh)
    uv = mesh.uv_layers.active.data
    visible = []
    for idx, v in enumerate(mesh.vertices):
        x, y, z = v.co
        if src[idx, 2] > 1.375 and abs(src[idx, 0]) < (
            0.098 if src[idx, 2] > 1.485 else 0.061
        ):
            visible.append(idx)
        elif abs(src[idx, 0]) > 0.30 and (p.sole - z / unit) > min(
            p.cuff[1] - 43, p.wrist[1] - 42
        ):
            visible.append(idx)
    for poly in mesh.polygons:
        poly.use_smooth = True
        if abs(poly.center.x) > 0.13 * k:
            poly.material_index = 1
        elif poly.center.z > (p.sole - p.neck - 62) * unit:
            for idx in poly.loop_indices:
                v = mesh.vertices[mesh.loops[idx].vertex_index].co
                uv[idx].uv = project(v, poly.center.y > 0.004)
    if matched:
        fit.painted_arms(body,p,unit,rgba.reshape(1024,1536,4)[::-1],visible)
    group = body.vertex_groups.new(name="Visible")
    group.add(visible, 1, "REPLACE")
    mod = body.modifiers.new("Clothing coverage", "MASK")
    mod.vertex_group = group.name
    return body, rig, names


def blend(a, b, t):
    t = max(0, min(1, t))
    return {a: 1 - t, b: t}


def trunk(y):
    levels = [
        (p.neck + 64, 3),
        (p.waist[0] - 50, 2),
        (p.waist[0] + 16, 1),
        (p.waist[0] + 65, 0),
    ]
    for (a, i), (b, j) in zip(levels, levels[1:]):
        if y <= b:
            return blend(i, j, (y - a) / (b - a))
    return {0: 1}


def tube(label, rows, n=32, mat=None, flat=False):
    # rows contain functions of angle returning (position,weights). Winding will be corrected.
    verts = []
    weights = []
    faces = []
    for r, fn in enumerate(rows):
        for i in range(n):
            v, g = fn(2 * pi * i / n)
            verts.append(v)
            weights.append(g)
            if r:
                a = (r - 1) * n + i
                b = (r - 1) * n + (i + 1) % n
                faces.append((a, b, b + n, a + n))
    mesh = B.data.meshes.new(label)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = B.data.objects.new(label, mesh)
    B.context.collection.objects.link(obj)
    obj.parent = rig
    mesh.materials.append(mat or paint)
    if (mesh.polygons[0].center - sum(verts[:n], Vector()) / n).dot(
        mesh.polygons[0].normal
    ) < 0:
        mesh.flip_normals()
        mesh.update()
    uvs = mesh.uv_layers.new().data
    for poly in mesh.polygons:
        poly.use_smooth = not flat
        isback = poly.normal.y > 0
        if label.startswith(("Coat", "Sleeve", "Leg", "Shoe", "Hair", "Cap")):
            isback = cos(2 * pi * (poly.index % n + 0.5) / n) < 0
        for idx in poly.loop_indices:
            loc = verts[mesh.loops[idx].vertex_index]
            if label.startswith("Hair") and not matched:
                isback = True
            if label.startswith("Sleeve"):
                sign = 1 if loc.x > 0 else -1
                # Two orthographic panels. Pull the side seam inside the cloth silhouette.
                vertex = mesh.loops[idx].vertex_index
                row = vertex // n
                aa = 2 * pi * (vertex % n) / n
                t = [
                    -0.1,
                    -0.065,
                    -0.018,
                    0.04,
                    0.14,
                    0.25,
                    0.4,
                    0.46,
                    0.51,
                    0.56,
                    0.66,
                    0.75,
                    0.82,
                    0.84,
                    0.93,
                    1,
                    1,
                    0.92,
                    0.78,
                ][row]
                sx, sy, sr = p.shoulder
                ex, ey, er = p.cuff
                t = max(0, t)
                normal = Vector((ey - sy, sx - ex)).normalized()
                r = (sr * (1 - t) + er * t) * (0.66 + 0.29 * t) * sin(aa)
                if polished:
                    r *= 0.94 - 0.09*abs(sin(aa))**2
                xx = sx + (ex - sx) * t + r * normal.x
                yy = sy + (ey - sy) * t + r * normal.y
                if name == "scholar":
                    yy -= 22 * sin(aa) * t**3
                if name == "shen-zhao":
                    yy += 9 * t**4
                if matched:
                    if name=="shen-zhao":
                        yy+=8*t**4
                    xx=.65*xx+.35*abs(loc.x/unit)
                    yy=.4*yy+.6*(p.sole-loc.z/unit)
                loc = point(sign * xx, yy)
            if polished and label == "Coat":
                # Wrap plain lining from the back panel behind physical accessories.
                y = p.sole - poly.center.z/unit
                x = poly.center.x/unit
                limits = {
                    "shen-zhao": (407, 531, 46, 51),
                    "trader": (491, 633, 999, 86),
                    "embroiderer": (402, 568, 35, 38),
                    "physician": (416, 556, 55, 48),
                    "scholar": (406, 570, 62, 999),
                    "keeper": (430, 519, 999, 65),
                    "butcher": (451, 596, 999, 80),
                }
                if name in limits:
                    y0, y1, left, right = limits[name]
                    if y0 < y < y1 and (x < -left or x > right):
                        isback = True
                        if name == "embroiderer":
                            loc = point(-min(77, abs(loc.x/unit)*.80), p.sole-loc.z/unit)
                        elif name == "shen-zhao":
                            loc = point(loc.x/unit * .51, p.sole-loc.z/unit)
            if polished and label.startswith(("Abacus", "Thread", "Embroidery", "Talisman", "Folded", "Book", "Medicine", "Gourd", "Keys", "Sheath", "Bronze")):
                isback = False
            if matched and label=="Kerchief tail":
                isback = True
                loc=point(loc.x*.23/unit, min(167,p.sole-loc.z/unit))
            if matched and label=="Coat" and name=="embroiderer":
                v=verts[mesh.loops[idx].vertex_index]
                xx=v.x/unit
                yy=p.sole-v.z/unit
                # Match skirt grain behind the two physical tools. Run the join
                # lengthwise with the pleats instead of across horizontal rows.
                if isback and yy>358:
                    strength=min(1,max(0,(yy-350)/38),max(0,(675-yy)/133))
                    clean=-abs(xx)*.69
                    loc=point(xx+(clean-xx)*strength,yy)
            uvs[idx].uv = project(loc, isback)
    for key in set().union(*weights):
        group = obj.vertex_groups.new(name=names[key])
        for i, row in enumerate(weights):
            if row.get(key, 0) > 0:
                group.add([i], row[key], "REPLACE")
    obj.modifiers.new("GNM", "ARMATURE").object = rig
    return obj


def wardrobe(raw):
    # Align TripoSG to garment landmarks, sample depth away from sleeve and prop silhouettes.
    width = p.cuff[0] + p.cuff[2]
    pts = raw.copy()
    pts[:, 0] *= width / np.quantile(abs(raw[:, 0]), 0.995)
    pts[:, 1] *= width / np.quantile(abs(raw[:, 0]), 0.995)
    pts[:, 2] = np.interp(
        -raw[:, 2], np.quantile(-raw[:, 2], [0.003, 0.997]), [p.neck, p.hem[0]]
    )
    waist, wr = p.waist
    hem, hr = p.hem
    sx, sy, sr = p.shoulder
    chest = wr * 1.11 if name != "trader" else 114
    stations = [
        (p.neck, 30),
        (p.neck + 12, 45),
        (sy - 21, sx * 0.90),
        (sy, sx + 8),
        (sy + 38, chest + 4),
        (waist - 50, chest),
        (waist - 21, wr + 4),
        (waist - 14, wr),
        (waist, wr + 2),
        (waist + 15, wr),
        (waist + 23, wr + 7),
        (min(waist + 114, hem - 10), p.hip),
        (hem, hr),
    ]
    ys = sorted(set([r[0] for r in stations] + list(range(sy, hem, 16))))
    if bespoke:
        rise, drop, _, _, _, pleats = CUT[name]
        top, bottom = sy - rise, sy + drop
        ys = sorted([y for y in ys if y < top or y > bottom] + list(np.linspace(top, bottom, 7)))
        seam_start = ys.index(top)
    if polished:
        ys = sorted(set(ys + [hem-13, hem-10, hem-4, hem-2]))
    depths = []
    for y in ys:
        radius = np.interp(y, *zip(*stations))
        band = pts[(abs(pts[:, 2] - y) < 14) & (abs(pts[:, 0]) < radius * 0.81)]
        if len(band) > 10:
            near, far = np.quantile(band[:, 1], [0.04, 0.96])
            depths.append((y, (far - near) * 0.5))
    assert len(depths) > 5
    stats["sections"] = depths
    rows = []
    if matched:
        guide = fit.sections(alpha,p)
    for y in ys:
        rx = np.interp(y, *zip(*stations))
        if matched:
            rx = fit.cut(name,p,guide,y,rx)
        sampled = np.interp(y, *zip(*depths))
        d = 0.63 * np.clip(sampled, rx * 0.56, rx * 1.08) + 0.37 * rx * 0.82
        if name == "trader" and y > sy:
            d *= 1.12
        if y <= p.neck + 12:
            d = 38 if y == p.neck else 44

        def ring(a, y=y, rx=rx, d=d):
            drop = max(0, min(1, (y - waist - 18) / 140))
            folds = drop * (0.035 * cos(16 * a) + 0.02 * sin(23 * a))
            if bespoke:
                folds = drop * (0.042 * cos(pleats * a) + 0.012 * sin((pleats + 5) * a))
            yy = y - max(0, 1 - (hem - y) / 65) * 10 * sin(a) ** 2
            if matched:
                fall=max(0,1-(hem-y)/65)
                yy -= fall * (10 if name in ("trader","embroiderer","scholar","paper-artisan") else 4)*sin(a)**2
                if name=="keeper":
                    yy-=fall*17*max(0,-sin(a))
                if name=="ferry-worker":
                    yy+=fall*(3*sin(11*a)+2*cos(27*a))
                folds *= .61+.39*cos(a)**2
            weights = trunk(y)
            if polished:
                folds += np.interp(hem-y, [0,2,4,10,13], [0,.015,.019,.015,0])
                # Carry each side with its own leg, leaving a broad centre fold.
                progress = max(0, min(1, (y-p.sole*.51)/150))
                if progress:
                    follow = progress * (0.52 + 0.34*abs(sin(a)))
                    side = 0.5 + 0.5*np.tanh(3.2*sin(a))
                    knee = np.clip((y-p.sole+295)/105, 0, 1)
                    weights = {0:1-follow}
                    for bone, share in ((56,1-side),(60,side)):
                        weights[bone] = follow * share * (1-knee)
                        weights[bone+1] = follow * share * knee
                    # glTF supports four primary weights.
                    top = sorted(weights.items(), key=lambda x:-x[1])[:4]
                    total = sum(v for _,v in top)
                    weights = {g:v/total for g,v in top}
            return point(
                rx * sin(a) * (1 + folds), yy, -(fit.collar(name,p,a,y,d) if matched else d) * cos(a) * (1 + folds)
            ), weights

        rows.append(ring)
    if polished:
        edge = rows[-1]
        for inset, rise in ((0.977, 0), (0.967, 4), (0.941, 20)):
            def lining(a, inset=inset, rise=rise):
                v, weights = edge(a)
                return Vector((v.x*inset,v.y*inset,v.z+rise*unit)), weights
            rows.append(lining)
    coat = tube("Coat", rows, 80)
    sleeves = []
    # A separate neck facing remains inside the upper garment when the head rotates.
    inner = []
    for y, r, depth in [
        (p.neck - 16, 21, 22),
        (p.neck - 3, 27, 29),
        (p.neck + 8, 30, 34),
        (p.neck + 35, 32, 36),
    ]:
        inner.append(
            lambda a, y=y, r=r, depth=depth: (
                point(r * sin(a), y, -depth * cos(a)),
                blend(4, 3, (y - p.neck) / 30),
            )
        )
    tube("Coat facing", inner, 36)
    for side, sg in enumerate((-1, 1)):
        s = 8 + 24 * side
        u = np.array([p.wrist[0] - sx, p.wrist[1] - sy], float)
        u /= np.linalg.norm(u)
        length = np.linalg.norm([p.wrist[0] - sx, p.wrist[1] - sy])
        cuffx, cuffy, cr = p.cuff
        q = np.array([u[1], -u[0]])
        rows = []
        for t, m in [
            (-0.10, 0.18),
            (-0.065, 0.49),
            (-0.018, 0.72),
            (0.04, 0.88),
            (0.14, 0.97),
            (0.25, 0.97),
            (0.4, 0.96),
            (0.46, 1.01),
            (0.51, 0.95),
            (0.56, 1),
            (0.66, 1),
            (0.75, 1),
            (0.82, 1),
            (0.84, 1.06),
            (0.93, 1.06),
            (1, 1.05),
            (1, 0.90),
            (0.92, 0.91),
            (0.78, 0.90),
        ]:
            xy = np.array([sx + (cuffx - sx) * t, sy + (cuffy - sy) * t], float)
            xy += np.array([-13.0, 1.0]) * max(0, 1 - t / 0.32)
            # Keep the forearm inside the sleeve lumen. Fit across the arm, not along it.
            deviation = (xy - [sx, sy]) @ q
            xy -= q * deviation * 0.88 * min(1, max(t, 0) * 2)
            if name == "scholar":
                xy -= q * (5 if matched else 10) * t
            if matched:
                xy += (np.array([cuffx,cuffy])-xy)*max(0,t-.8)*.45
                if name == "shen-zhao":
                    xy[0] -= 5*t
            rel = pts[:, [0, 2]] * [sg, 1] - xy
            band = pts[(abs(rel @ u) < 15) & (abs(rel @ q) < cr * 1.3)]
            r = sr + (cr - sr) * max(0, t)
            generated = (
                np.ptp(np.quantile(band[:, 1], [0.04, 0.96])) / 2
                if len(band) > 8
                else r
            )
            d = np.clip(generated, r * 0.96, r * 1.22)
            if t > 0.4:
                d = max(d, 37 * p.arm)
                r = max(r, 34 * p.arm)
            if name in ("ferry-worker", "butcher") and t > 0.32:
                extra = np.clip((t - 0.32) * 4, 0, 1)
                r += 10 * extra
                d += 11 * extra

            def sleeve(a, xy=xy, r=r, d=d, m=m, t=t):
                rx = r * m * (1 + 0.034 * cos(a * 7 + 5 * t))
                if matched:
                    rx *= 1-.06*max(0,1-abs(t-.48)*3)
                v = xy + q * rx * sin(a)
                if name == "scholar":
                    v[1] += max(t, 0) ** 3 * (37 if matched else 24) * (-sin(a))
                b = ((xy - [sx, sy]) @ u) / length
                return point(
                    sg * v[0], v[1], -d * m * cos(a) - 9 * b + 14 * (1 - abs(2 * b - 1))
                ), blend(s + 1, s + 2, (b - 0.395) / 0.21)

            rows.append(sleeve)
        sleeves.append(tube("Sleeve" + str(side), rows, 32))
        leg = 56 + 4 * side
        rows = []
        bottom = p.sole
        start = min(hem - 44, bottom - 115)
        wide = name in ("trader", "butcher")
        lower = p.pants
        for y in sorted(
            set(
                [start, lower - 16, lower - 3, lower + 3, bottom - 46]
                + list(range(start, bottom - 40, 6 if matched else 16))
            )
        ):
            if y < start or y > bottom - 40:
                continue
            if y < lower:
                r = min(p.ankle * 0.91, 65 if wide else 51)
                if y >= lower - 16:
                    r *= 0.80
            else:
                r = 21 if name == "ferry-worker" else min(p.ankle * 0.83, 29)
            taper = np.clip((y - hem + 25) / 83, 0, 1)
            axis = (1 - taper) * min(p.ankle, hr * 0.48) + taper * p.ankle
            r = min(r, axis * 0.95)
            if y <= hem + 6:
                r = min(r, hr - axis - 6)
            if y < hem + 65 and name in ("ferry-worker", "trader"):
                axis = min(axis, hr * 0.47)
                r = min(hr - axis - 6, axis + 3)
            if name == "ferry-worker" and y < lower:
                axis = min(axis, 61)
                r = min(50, r)
            if (
                name in ("paper-artisan", "elder", "embroiderer", "scholar")
                and y > hem - 28
            ):
                r = min(r, 21)

            if polished and y > lower:
                r *= np.interp(bottom-y, [40,75,142,210,250], [.83,.87,1.14,1.04,.98])
            if matched:
                axis,r = fit.leg_section(alpha,p,sg,y,axis,r)
            def trouser(a, y=y, r=r, axis=axis):
                return point(
                    sg * axis + r * sin(a) * (1 + 0.04 * cos(9 * a)),
                    y,
                    8 - r * 1.09 * cos(a),
                ), blend(leg, leg + 1, (y - bottom + 285) / 80)

            rows.append(trouser)
        tube("Leg" + str(side), rows, 28)
        rows = []
        for y, rx, dep, shift in [
            (62, 20, 22, 12),
            (40, 27, 33, 7),
            (28, 30, 57, -14),
            (17, 33, 75, -28),
            (7, 33, 76, -28),
            (1, 32, 75, -28),
            (0, 0.05, 0.05, -28),
        ]:

            center = p.ankle
            if matched and y:
                center,rx = fit.leg_section(alpha,p,sg,bottom-y,center,rx)
                rx /= min(p.ankle / 37, 1)
            def shoe(a, y=y, rx=rx, dep=dep, shift=shift,center=center):
                return point(
                    sg * (center + 4 * cos(a)) + rx * sin(a) * min(p.ankle / 37, 1),
                    bottom - y,
                    shift - dep * cos(a),
                ), {leg + 2: 1}

            rows.append(shoe)
        tube("Shoe" + str(side), rows)
    if bespoke:
        stats["tailoring"] = assemble(name, coat, sleeves, seam_start, unit, project, names)
        return
    return coat


def headwear():
    def piece(label, rows, mat=None, x=0, depth=0):
        tube(
            label,
            [
                lambda a, y=y, r=r, d=d: (
                    point(x + r * sin(a), y, depth - d * cos(a)),
                    {5: 1},
                )
                for y, r, d in rows
            ],
            32,
            mat,
        )

    if name == "temple-keeper":
        return
    radius = p.radius + 4
    start = p.skull
    end = p.eye - 25
    top = {"shen-zhao": 17, "scholar": 15, "elder": 18, "trader": 39}.get(
        name, start - 5
    )
    if matched:
        fit.headdress(name,p,point,tube)
    elif name in ("shen-zhao", "scholar", "elder", "trader", "butcher"):
        if bespoke and name == "trader":
            top, end = 6, 94
        if name == "butcher":
            top = 42
            radius = 46
        piece(
            "Cap",
            [
                (top, 1, 1),
                (
                    top + 3,
                    radius * (0.78 if name in ("shen-zhao", "scholar") else 0.43),
                    36,
                ),
                (top + 13, radius * 0.91, 57),
                (end - 10, radius, 65),
                (end - 5, radius + 1, 66),
                (end, radius, 65),
                (end, radius * 0.86, 53),
            ],
            depth=-12,
        )
    if bespoke and name == "trader":
        return
    if name not in ("shen-zhao", "scholar", "elder", "paper-artisan"):
        y = {
            "trader": 26,
            "paper-artisan": 45,
            "embroiderer": 16,
            "keeper": 30,
            "butcher": 14,
            "physician": 13,
            "ferry-worker": 12,
        }[name]
        r = {
            "trader": 9,
            "paper-artisan": 32,
            "embroiderer": 29,
            "keeper": 14,
            "butcher": 16,
            "physician": 19,
            "ferry-worker": 19,
        }[name]
        piece(
            "Hair Knot",
            [
                (y, 0.1, 0.1),
                (y + r * 0.3, r * 0.84, r * 0.85),
                (y + r, r, r),
                (max(y + r * 1.83, p.skull + 4), r * 0.74, r * 0.8),
                (max(y + r * 2, p.skull + 13), 1, 1),
            ],
            depth=4,
        )
    if name in ("ferry-worker", "physician", "keeper", "butcher", "embroiderer"):
        piece(
            "Hair tie",
            [(p.skull - 10, 11, 10), (p.skull + 3, 14, 13), (p.skull + 15, 14, 14)],
            mat=material("Hair cord", (0.064, 0.037, 0.022)),
            depth=5,
        )
    if name in ("paper-artisan", "embroiderer", "elder", "shen-zhao", "scholar"):
        y = {
            "paper-artisan": 99,
            "embroiderer": 72,
            "elder": 116,
            "shen-zhao": 100,
            "scholar": 94,
        }[name]
        r = 27 if name in ("paper-artisan", "embroiderer") else 19
        piece(
            "Hair Coil",
            [
                (y - r, 1, 1),
                (y - 0.72 * r, 0.72 * r, 0.72 * r),
                (y, r, r),
                (y + 0.72 * r, 0.72 * r, 0.72 * r),
                (y + r, 1, 1),
            ],
            depth=45,
        )


def ornaments():
    # Volume behind the projected belt accessories, following the pelvis in the bind pose.
    def prop(label, x, y, rx, h, d, depth, box=False, joint=0):
        rows = []
        for t, r in [
            (-1, 0.01),
            (-0.98, 0.91 if box else 0.24),
            (-0.8, 1 if box else 0.66),
            (0, 1),
            (0.8, 1 if box else 0.66),
            (0.98, 0.94 if box else 0.24),
            (1, 0.01),
        ]:

            def row(a, t=t, r=r):
                def rounded(z):
                    return np.sign(z) * abs(z) ** (0.24 if box else 1)

                return point(
                    x + rx * r * rounded(sin(a)),
                    y + h * t,
                    d - depth * r * rounded(cos(a)),
                ), {joint: 1}

            rows.append(row)
        tube(label, rows, 32)
        if polished and joint == 0 and label not in ("Folded paper", "Gourd neck"):
            belt, radius = p.waist
            # Two waxed tie strands from inside the sash through the accessory top.
            for side in (-1, 1):
                strand = []
                for t in (0, .24, .55, .8, 1):
                    xx = np.sign(x)*radius*.53*(1-t) + (x + side*rx*.49)*t
                    yy = (belt-2)*(1-t) + (y-h*.49)*t
                    dd = -radius*.47*(1-t) + d*t - sin(pi*t)*20
                    strand.append(lambda a, xx=xx, yy=yy, dd=dd:
                        (point(xx+2.4*sin(a),yy,dd-2.4*cos(a)), {0:1}))
                tube("Waxed tie", strand, 8, cord)

    if polished:
        cord = material("Braided cord", (.18, .055, .022))
    if name == "shen-zhao":
        prop("Talisman pouch", -75, 480, 23, 38, -60, 23, True)
        prop("Folded paper", -67, 438, 14, 13, -58, 8, True)
        rows = []
        for y, r in [
            (380, 3),
            (418, 2),
            (451, 3),
            (454, 8),
            (470, 10),
            (480, 15),
            (487, 15),
            (488, 12),
            (482, 10),
        ]:
            rows.append(
                lambda a, y=y, r=r: (
                    point(
                        70 + (y - 416) * 0.14 + r * sin(a),
                        y,
                        -29 - 0.33 * (y - 380) - r * cos(a),
                    ),
                    {0: 1},
                )
            )
        tube("Bronze bell", rows, 20)
    elif name == "scholar":
        prop("Book satchel", -92, 492, 21, 66, -50, 28, True)
    elif name == "physician":
        prop("Medicine chest", 94, 484, 40, 50, -60, 35, True)
        prop("Gourd", -90, 513, 24, 25, -59, 24)
        prop("Gourd neck", -78, 472, 14, 16, -60, 14)
        prop("Beard", 0, 174 if matched else 168, 20 if matched else 18, 37 if matched else 35, -73, 14, False, 5)
    elif name == "trader":
        prop("Abacus", 123, 562, 25, 58, -78, 15, True)
    elif name == "embroiderer":
        prop("Embroidery hoop", -72, 517, 34, 42, -68 if polished else -87, 11)
        prop("Thread", 77, 469, 11, 27, -52 if polished else -72, 11, True)
        prop("Thread", 56, 441, 11, 24, -55 if polished else -74, 11, True)
    elif name == "keeper":
        prop("Keys", 84, 474, 12, 40, -83, 7, True)
    elif name == "butcher":
        prop("Sheath", 109, 520, 21, 61, -91, 18, True)
    if name in ("paper-artisan", "embroiderer", "keeper", "physician"):
        gold = material("Bamboo", (0.29, 0.135, 0.043))

        def pin(x, y, length, slant):
            rows = []
            for u, r in ([(-1,.2),(-.92,5),(-.77,5),(-.65,2),(.8,1.6),(1,.1)] if matched and name in ("keeper","physician") else [(-1, 0.1), (-0.96, 1.9), (0.83, 2), (1, 0.1)]):
                rows.append(
                    lambda a, u=u, r=r: (
                        point(
                            x + u * length, y + u * slant + r * sin(a), 29 + r * cos(a)
                        ),
                        {5: 1},
                    )
                )
            tube("Hairpin", rows, 12, gold)

        if name == "keeper":
            pin(0, 48, 45, 0)
        if name == "physician":
            pin(-15, 43, 40, -2)
            if matched:
                prop("Jade leaf",-42,42,11,7,22,6,False,5)
        if name == "paper-artisan":
            pin(36, 84, 44, 11)
            prop("Folded paper bloom", 53, 84, 12, 14, 17, 13, False, 5)
        if name == "embroiderer":
            pin(0, 48, 64, -10)
            pin(8, 57, 61, -1)
            prop("Camellia", -39, 50, 16, 15, -10, 16, False, 5)


def make(key):
    global name, p, unit, stats, img, alpha, paint, flesh, body, rig, names, rgba
    name = key
    p = fit.profile(key,P[key]) if matched else P[key]
    unit = p.height / (p.sole - p.skull)
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(w / "raw" / (name + ".glb")))
    obj = next(o for o in B.context.scene.objects if o.type == "MESH")
    stats = islands(obj.data)
    stats.pop("face_ids")
    raw = np.array([obj.matrix_world @ v.co for v in obj.data.vertices])
    B.ops.wm.read_factory_settings(use_empty=True)
    img = B.data.images.load(
        str(w / "refs" / (("shen" if key == "shen-zhao" else name) + ".png"))
    )
    img.pack()
    rgba = np.empty(1536 * 1024 * 4, dtype="f")
    img.pixels.foreach_get(rgba)
    alpha = rgba.reshape(1024, 1536, 4)[::-1, :, 3]
    paint = material("Front and back | " + name)
    rgb = (
        (0.56, 0.32, 0.19)
        if name not in ("paper-artisan", "embroiderer", "scholar")
        else (0.74, 0.48, 0.34)
    )
    if name in ("ferry-worker", "butcher", "elder", "shen-zhao"):
        rgb = (0.38, 0.185, 0.097)
    flesh = material("Hands", rgb)
    body, rig, names = skin()
    wardrobe(raw)
    if matched:
        fit.shoulder_line(B.data.objects["Tailored_"+name],alpha,p,unit)
    headwear()
    ornaments()
    if matched:
        fit.details(name,p,point,tube,material)
    B.context.view_layer.update()
    B.context.preferences.filepaths.save_version = 0
    B.ops.wm.save_as_mainfile(filepath=str(out / (name + ".blend")), compress=True)
    B.context.view_layer.objects.active = body
    B.ops.object.modifier_move_up(modifier="Clothing coverage")
    B.ops.object.modifier_apply(modifier="Clothing coverage")
    B.ops.export_scene.gltf(
        filepath=str(out / (name + ".glb")),
        export_format="GLB",
        export_animations=False,
    )
    (out / (name + ".json")).write_text(json.dumps(stats))
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(out / (name + ".glb")))
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "recast"))
    from studio import shoot

    if "--fast" in sys.argv[: sys.argv.index("--")]:
        return
    shoot(out / (name + ".png"), (0, 0, p.height * 0.503), p.height * 1.18, 0.19, 900)


for key in sys.argv[sys.argv.index("--") + 1 :]:
    make(key)
