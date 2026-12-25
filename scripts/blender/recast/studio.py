import bpy as B
from pathlib import Path

w = Path(".local/recast").resolve()
a = Path("prototypes/gui_deng_town/assets")
files = [
    a / "shen-zhao.glb",
    a / "spirits/innkeeper/keeper.glb",
    *sorted((a / "spirits/faces").glob("*.glb")),
    *sorted((w / a / "townsfolk").glob("*.glb")),
]


def load(f):
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(f.resolve()))
    for o in B.context.scene.objects:
        o.animation_data_clear()
        if o.type == "ARMATURE":
            o.data.pose_position = "REST"
    B.context.view_layer.update()


from mathutils import Vector
import bmesh


def bones():
    rig = next(o for o in B.context.scene.objects if o.type == "ARMATURE")
    return {
        b.name.lower().replace("_", ""): rig.matrix_world @ b.head_local
        for b in rig.data.bones
    }


def meshes():
    return [o for o in B.context.scene.objects if o.type == "MESH"]


def shoot(path, center, size, angle=0, res=512):
    from math import sin, cos

    sc = B.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.world = B.data.worlds.new("Fill")
    sc.world.color = (0.65, 0.69, 0.76)

    def point(o, x, y, z):
        o.location = Vector(center) + Vector((x, y, z))
        o.rotation_euler = (
            (Vector(center) - o.location).to_track_quat("-Z", "Y").to_euler()
        )

    B.ops.object.camera_add()
    cam = sc.camera = B.context.object
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = size
    point(cam, 5 * sin(angle), -5 * cos(angle), 0)
    for x, y, z, e in [(-3, -4, 4, 560), (2, 2, 3, 430)]:
        B.ops.object.light_add(type="AREA")
        l = B.context.object
        l.data.energy = e
        l.data.size = 3
        point(l, x, y, z)
    sc.render.filepath = str(path)
    B.ops.render.render(write_still=True)


def trim(o, exclude):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(
        bm,
        geom=[
            v
            for v in bm.verts
            if exclude(o.matrix_world @ v.co)
            or sum(
                g.weight
                for g in o.data.vertices[v.index].groups
                if o.vertex_groups[g.group].name.lower().startswith(("hand", "finger"))
            )
            > 0.48
        ],
        context="VERTS",
    )
    bm.to_mesh(o.data)
    bm.free()


def parts(f):
    load(f)
    j = bones()
    print(f.stem, list(j), flush=True)
    top = j["neck"].z
    wrist = j["hand.l"].z
    h = top - j["foot.l"].z
    low = wrist - 0.15 * h
    for o in meshes():
        if o.data.shape_keys:
            o.shape_key_clear()
        trim(
            o,
            lambda v: (
                v.z > top
                or v.z < low
                or (abs(v.x) > 0.15 * h and v.z < wrist + 0.043 * h)
            ),
        )
    shoot(w / (f.stem + ".png"), (0, 0, (top + low) / 2), 0.74 * h)


if __name__ == "__main__":
    for f in files:
        parts(f)
