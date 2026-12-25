"""Join the shoulder panels before export, preserving the artwork on each side."""
from math import pi, sin, cos

import bpy
import bmesh
from mathutils import Vector

# Rise, armhole depth, first retained sleeve row, cap lift, outward ease, pleat count.
CUT = {
    "shen-zhao": (24, 63, 6, 17, 13, 15),
    "keeper": (22, 61, 7, 16, 15, 13),
    "ferry-worker": (19, 52, 9, 13, 12, 10),
    "paper-artisan": (20, 50, 6, 15, 9, 20),
    "temple-keeper": (29, 67, 6, 19, 12, 12),
    "scholar": (22, 64, 6, 16, 11, 18),
    "physician": (23, 51, 8, 14, 11, 14),
    "butcher": (30, 58, 9, 15, 16, 11),
    "elder": (20, 60, 6, 12, 12, 15),
    "trader": (26, 70, 6, 20, 16, 14),
    "embroiderer": (21, 55, 6, 15, 9, 24),
}


def assemble(key, coat, sleeves, start, unit, project, names):
    _, _, first, lift, ease, _ = CUT[key]
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    deform = bm.verts.layers.deform.new()
    groups = {g.name: g.index for g in coat.vertex_groups}

    def group(name):
        if name not in groups:
            groups[name] = coat.vertex_groups.new(name=name).index
        return groups[name]

    def panel(obj, skip):
        mesh = obj.data
        coords = mesh.uv_layers.active.data
        verts = {}
        for face in mesh.polygons:
            if skip(face.index):
                continue
            for i in face.vertices:
                if i in verts:
                    continue
                src = mesh.vertices[i]
                verts[i] = v = bm.verts.new(src.co)
                for g in src.groups:
                    v[deform][group(obj.vertex_groups[g.group].name)] = g.weight
            f = bm.faces.new([verts[i] for i in face.vertices])
            for loop, i in zip(f.loops, face.loop_indices):
                loop[uv].uv = coords[i].uv
        return verts

    torso = panel(coat, lambda i: start <= i // 80 < start + 6 and 15 <= i % 40 < 25)
    for side, sg in enumerate((-1, 1)):
        arm = panel(sleeves[side], lambda i: i < first * 32)
        # Six rows by ten columns gives a closed 32-edge armscye.
        outline = ([(i, -5) for i in range(3, 0, -1)]
                   + [(0, j) for j in range(-5, 5)]
                   + [(i, 5) for i in range(6)]
                   + [(6, j) for j in range(5, -5, -1)]
                   + [(i, -5) for i in range(6, 3, -1)])
        rim = [torso[(start+i)*80 + 40 - sg*20 + sg*j] for i, j in outline]
        end = [arm[first*32+i] for i in range(32)]
        upper = group(names[9 + 24*side])
        for i, v in enumerate(rim):
            share = 0.12 + 0.09*sin(i*pi/16)
            for g in list(v[deform].keys()):
                v[deform][g] *= 1-share
            v[deform][upper] = share
        # Use the original two UV boundaries to avoid sampling transparent
        # pixels outside the painted shoulder. Keep two UVs at the side seam.
        def boundary(v, back):
            options = [loop[uv].uv.copy() for loop in v.link_loops]
            return min(options, key=lambda x: abs(x.x-project(v.co,back)[0]))

        limits = {(i, back): (boundary(rim[i], back), boundary(end[i], back))
                  for back in (True, False) for i in range(32)}
        prev = rim
        for step in range(1, 7):
            t = step / 6
            ring = []
            for i, (v, w) in enumerate(zip(rim, end)):
                if step == 6:
                    ring.append(w)
                    continue
                a = i*pi/16
                cap = max(0, sin(a))
                offset = Vector((sg*ease*(0.3+0.7*sin(a)), -cos(a)*7, lift*cap))
                mid = bm.verts.new(v.co.lerp(w.co, t) + unit*4*t*(1-t)*offset)
                # Soft transition from upper spine to arm and elbow.
                factor = t*t*(3-2*t)
                for src, amount in ((v, 1-factor), (w, factor)):
                    for g, value in src[deform].items():
                        mid[deform][g] = mid[deform].get(g, 0) + amount*value
                ring.append(mid)
            for i in range(32):
                j = (i+1)%32
                f = bm.faces.new([prev[i], prev[j], ring[j], ring[i]])
                for loop, index, row in zip(f.loops, (i,j,j,i), (step-1,step-1,step,step)):
                    a, b = limits[index, 8 <= i < 24]
                    loop[uv].uv = a.lerp(b, row / 6)
            prev = ring
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    for f in bm.faces:
        f.smooth = True
    assert all(e.is_manifold or e.is_boundary for e in bm.edges)
    assert sum(e.is_boundary for e in bm.edges) == 2*80 + 2*32
    seen = set()
    stack = [next(iter(bm.verts))]
    while stack:
        v = stack.pop()
        if v not in seen:
            seen.add(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    assert len(seen) == len(bm.verts)
    bm.to_mesh(coat.data)
    bm.free()
    coat.data.update()
    coat.name = coat.data.name = "Tailored_" + key
    for sleeve in sleeves:
        mesh = sleeve.data
        bpy.data.objects.remove(sleeve, do_unlink=True)
        bpy.data.meshes.remove(mesh)
    return dict(cut=CUT[key], connected_vertices=len(seen), shoulder_quads=384)
