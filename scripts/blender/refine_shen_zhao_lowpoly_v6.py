"""Stages S01, H01 and export, run on the previous stage's saved .blend."""
import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument("item", choices=("S01", "H01", "export"))
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
asset = bpy.data.collections["Shen Zhao | low poly"]
scene = bpy.context.scene
SKILL = Path(__file__).resolve().parents[2] / ".agents/skills/blender-python-modeling"
CREDIT = "Snow Rig (CC) Blender Foundation | studio.blender.org"
SOURCE = "https://studio.blender.org/characters/snow/v4/"
LICENSE = "https://creativecommons.org/licenses/by/4.0/"


def smooth(start, end, value):
    t = min(1.0, max(0.0, (value - start) / (end - start)))
    return t * t * (3.0 - 2.0 * t)


def change_world(obj, deform):
    matrix = obj.matrix_world
    inverse = matrix.inverted()
    for vert in obj.data.vertices:
        vert.co = inverse @ Vector(deform(*(matrix @ vert.co)))
    obj.data.update()


def shoulder():
    def contour(x, y, z):
        outer = smooth(.069, .20, abs(x))
        height = smooth(1.245, 1.448, z)
        return (x * (1 + .035 * outer * height),
                .014 + (y - .014) * (1 - .13 * outer * height),
                z - .025 * outer * height)

    def robe(x, y, z):
        weight = smooth(1.23, 1.40, z) * (1 - smooth(1.45, 1.526, z))
        x += .029 * weight * min(1, abs(x) / .123) * (-1 if x < 0 else 1)
        opening = smooth(1.456, 1.526, z) * (1 - smooth(-.055, -.004, y))
        y += .027 * opening
        z -= .047 * opening
        return contour(x, y, z)

    change_world(asset.objects["Upper robe"], robe)
    for obj in asset.objects:
        if obj.name.startswith(("Angular robe sleeve", "Patched right", "Patched shoulder",
                                "Patch stitch", "Raised ochre")):
            if obj.name == "Angular robe sleeve L":
                def left_sleeve(x, y, z):
                    cap = smooth(.135, .181, x) * (1 - smooth(.216, .259, x))
                    cap *= smooth(1.31, 1.391, z)
                    return contour(x, y, z + .029 * cap)
                change_world(obj, left_sleeve)
            else:
                change_world(obj, contour)

    def collar(x, y, z):
        upper = smooth(1.485, 1.542, z)
        return (.002 + (x - .002) * (.68 + .20 * upper),
                .012 + (y - .012) * (.66 + .21 * upper),
                z - .006 + .004 * upper)

    for name in ("Dark stand collar behind neck", "Narrow linen line above back collar"):
        change_world(asset.objects[name], collar)

    def neck(x, y, z):
        support = smooth(1.47, 1.532, z) * (1 - smooth(1.555, 1.595, z))
        return (x * (1 - .09 * support),
                y - .004 * support * (1 - smooth(-.035, -.010, y)), z)

    change_world(asset.objects["Contoured neck and exposed V chest"], neck)
    # Move the old support inside the narrower sleeve until the hand stage replaces it.
    for label in ("R", "L"):
        side = -1 if label == "R" else 1
        def arm(x, y, z):
            shift = smooth(1.04, 1.26, z)
            sleeve = .235 + (z - 1.147) * (.150 - .235) / (1.383 - 1.147)
            return (x + shift * (.58 * (side * sleeve - x) + side * .009),
                    y + shift * (.45 * (.026 - y)), z)
        change_world(asset.objects[f"Arm and palm {label}"], arm)


def snow_geometry():
    with bpy.data.libraries.load(str(SKILL / "assets/hands/Snow-Hand-R.blend")) as (source, dest):
        dest.objects = [name for name in source.objects if name == "Snow Hand.R"]
    hand, = dest.objects
    mesh = hand.data
    basis = [vert.co.copy() for vert in mesh.shape_keys.key_blocks["Basis"].data]
    faces = [tuple(poly.vertices) for poly in mesh.polygons]
    edges = {}
    for face in faces:
        for a, b in zip(face, face[1:] + face[:1]):
            key = tuple(sorted((a, b)))
            edges[key] = edges.get(key, 0) + 1
    boundary = {}
    for (a, b), count in edges.items():
        if count == 1:
            boundary.setdefault(a, []).append(b)
            boundary.setdefault(b, []).append(a)
    start = min(boundary)
    loop = [start]
    prev, current = start, boundary[start][0]
    while current != start:
        loop.append(current)
        prev, current = current, next(i for i in boundary[current] if i != prev)
    assert len(loop) == len(boundary) == 18
    assert max(basis[i].y for i in loop) - min(basis[i].y for i in loop) < .00002
    bpy.data.objects.remove(hand, do_unlink=True)
    return basis, faces, loop


def hand_and_arm(label, side, snow):
    source, source_faces, wrist = snow
    wrist_height = source[wrist[0]].y
    wrist_x = -.341 if side < 0 else .352
    wrist_y, wrist_z = -.052, .918
    def cross_section(x, z, twist):
        return (.65 * x * math.cos(twist) + .70 * z * math.sin(twist),
                .70 * z * math.cos(twist) - .65 * x * math.sin(twist))

    points = []
    for x, y, z in source:
        length = y - wrist_height
        curl = smooth(.103, .204, y) * (.025 + .020 * smooth(-.027, .056, x))
        twist = .50 * smooth(-.016, .083, y) + .14
        u, v = cross_section(x, z - curl, twist)
        drift = .020 * smooth(-.014, .135, y)
        points.append((wrist_x + side * (u + drift),
                       wrist_y - v + .049 * length,
                       wrist_z - .70 * length + .25 * u + .13 * curl))

    sections = [
        (.325, -.040, .958, 1.07, .32),
        (.294, -.019, 1.031, 1.32, .37),
        (.246, .018, 1.147, 1.45, .31),
        (.206, .026, 1.262, 1.38, .27),
        (.157, .028, 1.363, 1.33, .18),
    ]
    faces = list(source_faces)
    previous = wrist
    for x, y, z, radius, tilt in sections:
        ring = list(range(len(points), len(points) + len(wrist)))
        for i in wrist:
            u, _, v = source[i]
            u, v = cross_section(u, v, .14 * (1 - smooth(.926, 1.06, z)))
            points.append((side * (x + u * radius + (.010 if side > 0 else 0)),
                           y - v * radius, z + tilt * u))
        for index in range(len(wrist)):
            nxt = (index + 1) % len(wrist)
            faces.append((previous[index], previous[nxt], ring[nxt], ring[index]))
        previous = ring
    faces.append(tuple(previous))
    mesh = bpy.data.meshes.new(f"Snow basis and continuous arm {label}")
    mesh.from_pydata(points, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    assert all(edge.is_manifold for edge in bm.edges)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"Snow hand and arm {label}", mesh)
    asset.objects.link(obj)
    mesh.materials.append(bpy.data.materials["Skin • warm ochre"])
    obj["Attribution"] = CREDIT
    obj["Source"] = SOURCE
    obj["License"] = LICENSE
    obj["Modifications"] = "Reposed, rescaled, mirrored for left hand, joined at the wrist and simplified."
    decimate = obj.modifiers.new("Low-poly silhouette", "DECIMATE")
    decimate.ratio = .36
    for old in list(asset.objects):
        if old.name.startswith((f"Arm and palm {label}", f"Finger {label}", f"Thumb {label}")):
            bpy.data.objects.remove(old, do_unlink=True)


def hands():
    snow = snow_geometry()
    for label, side in (("R", -1), ("L", 1)):
        hand_and_arm(label, side, snow)
    scene["Hand attribution"] = CREDIT
    scene["Hand source"] = SOURCE
    scene["Hand license"] = LICENSE


def export():
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    total=0
    for obj in asset.objects:
        evaluated=obj.evaluated_get(graph)
        data=evaluated.to_mesh()
        data.calc_loop_triangles()
        total+=len(data.loop_triangles)
        evaluated.to_mesh_clear()
    scene["Asset triangles"]=total
    scene["Asset state"]="Static low-poly V6, shoulder and Snow hands refinement"
    scene.render.filepath="//shen-zhao-lowpoly-v6-render.png"
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination.with_suffix(".blend")))
    temp=bpy.data.collections.new("Temporary export")
    scene.collection.children.link(temp)
    groups={name:[] for name in ("Character","Bell","TalismanPouch")}
    bell=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
    pouch=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
    for obj in asset.objects:
        kind="Bell" if obj.name.startswith(bell) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
        data=bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph)
        copied=bpy.data.objects.new(obj.name+" export",data)
        temp.objects.link(copied)
        copied.matrix_world=obj.matrix_world.copy()
        groups[kind].append(copied)
    joined=[]
    for name,objects in groups.items():
        for obj in bpy.context.selected_objects:
            obj.select_set(False)
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        bpy.ops.object.join()
        objects[0].name=name
        joined.append(objects[0])
        if name == "Character":
            objects[0]["Hand attribution"] = CREDIT
            objects[0]["Hand source"] = SOURCE
            objects[0]["Hand license"] = LICENSE
            objects[0]["Hand modifications"] = "Reposed, mirrored, extended and simplified."
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in joined:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(args.destination.with_suffix(".glb")),export_format="GLB",
                             use_selection=True,export_animations=False,export_yup=True,export_extras=True)
    print("Asset triangles",total)

bpy.context.preferences.filepaths.save_version = 0
if args.item == "export":
    export()
else:
    {"S01": shoulder, "H01": hands}[args.item]()
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
