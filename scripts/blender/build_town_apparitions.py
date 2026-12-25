"""Build four low-poly spirits from the Jiangnan night market style sheet."""
import math
from pathlib import Path
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from apparition_style_geometry import STYLE_COLORS, innkeeper_details, keeper_details, lantern_spirit, paper_effigy


innkeeper, assets, output, *reference = map(Path, sys.argv[sys.argv.index("--") + 1:])
assets.mkdir(parents=True, exist_ok=True)
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(innkeeper))
scene = bpy.context.scene
scene.name = "归灯镇 · 河街四魂"
scene.unit_settings.system = "METRIC"
arm = next(obj for obj in scene.objects if obj.type == "ARMATURE")
body = next(obj for obj in scene.objects if obj.name.startswith("Innkeeper | continuous full body"))
assert body.find_armature() == arm
assert len(arm.data.bones) >= 50

palette = {
    "PalePaper": (.66,.65,.51,1), "PastedRim": (.74,.69,.48,1),
    "Hood": (.052,.055,.054,1), "HoodFold": (.10,.091,.076,1),
    "HoodTrim": (.24,.19,.13,1),
}
materials = {}


def material(name, rgba):
    if name not in materials:
        value = bpy.data.materials.new(name)
        value.diffuse_color = rgba
        value.use_nodes = True
        value.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = rgba
        value.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = .86
        materials[name] = value
    return materials[name]


for name, rgba in (palette | STYLE_COLORS).items():
    material(name, rgba)


class MeshParts:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.slots = []

    def add(self, vertices, faces, name):
        start = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(start+i for i in face) for face in faces)
        self.slots.extend([materials[name]] * len(faces))

    def revolve(self, profile, sides, name, angle=0.0):
        points = [(r * math.cos(angle+i*math.tau/sides), r * math.sin(angle+i*math.tau/sides), z)
                  for r,z in profile for i in range(sides)]
        faces = [tuple(range(sides))[::-1], tuple(range((len(profile)-1)*sides,len(profile)*sides))]
        faces.extend((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i)
                     for j in range(len(profile)-1) for i in range(sides))
        self.add(points,faces,name)

    def object(self, name, parent=None):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        slots = {slot:i for i,slot in enumerate(dict.fromkeys(self.slots))}
        for slot in slots:
            mesh.materials.append(slot)
        for poly, mat in zip(mesh.polygons, self.slots, strict=True):
            poly.material_index = slots[mat]
        if mesh.validate():
            raise RuntimeError(f"Invalid geometry in {name}")
        mesh.update()
        mesh.calc_loop_triangles()
        assert all(t.area > 1e-9 for t in mesh.loop_triangles), name
        obj = bpy.data.objects.new(name,mesh)
        scene.collection.objects.link(obj)
        obj.parent = parent
        return obj


def empty(name):
    result = bpy.data.objects.new(name,None)
    scene.collection.objects.link(result)
    return result


# Work on the complete, game-ready mannequin and retain its vertex groups and clip.
keeper_nodes = set(scene.objects)
omit = ("Ankle wrap", "Low cloth shoe", "Blue reflection", "Copper-russet hair tie", "Dull pupil",
        "Faceted topknot", "Hair cap", "Hair tie tail", "Moustache", "Raised brow",
        "Short grey sideburn", "Small pointed beard", "Low translucent shard", "Front sash knot", "Sash ")
for obj in tuple(keeper_nodes):
    if obj.type != "MESH":
        continue
    if obj.name.startswith(omit):
        keeper_nodes.remove(obj)
        bpy.data.objects.remove(obj,do_unlink=True)
        continue
    for i, slot in enumerate(obj.material_slots):
        name = slot.material.name
        old = slot.material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
        brightness = .28*old[0]+.55*old[1]+.17*old[2]
        if "skin" in name.lower():
            color = (.19+.40*brightness,.26+.43*brightness,.29+.41*brightness,1)
        elif "eye" in name.lower():
            color = (.034,.06,.068,1)
        elif "collar" in name.lower() or "flax" in name.lower():
            color = (.23+.24*brightness,.30+.22*brightness,.29+.23*brightness,1)
        else:
            color = (.044+.14*brightness,.050+.14*brightness,.050+.13*brightness,1)
        obj.material_slots[i].material = material("Veiled " + name,color)

hood = MeshParts()
rings = []
levels = [(1.375,.156,.145,.019,1.02),(1.485,.132,.130,.021,.70),
          (1.605,.137,.148,.010,.61),(1.688,.130,.152,.004,.34),
          (1.746,.090,.115,.020,.10),(1.787,.037,.056,.034,.09)]
cuts = 14
for z,rx,ry,center,cut in levels:
    ring = []
    for i in range(cuts+1):
        t = cut+(math.tau-2*cut)*i/cuts
        notch = .012*math.sin(i*2.9) if z<1.40 else .004*math.sin(i*2.4)
        ring.append((rx*math.sin(t),center-ry*math.cos(t),z+notch))
    rings.append(ring)
for level, (a,b) in enumerate(zip(rings,rings[1:])):
    for i in range(cuts):
        hood.add([a[i],a[i+1],b[i+1],b[i]],[(0,1,2),(0,2,3)],"HoodFold" if (i+level)%5==1 else "Hood")
hood.add(rings[-1], [tuple(range(cuts+1))], "Hood")
for end in (0,cuts):
    for a,b in zip(rings,rings[1:]):
        p,q = a[end],b[end]
        hood.add([p,q,(q[0]*1.08,q[1]-.010,q[2]),(p[0]*1.08,p[1]-.010,p[2])],[(0,1,2,3)],"HoodTrim")
hood_obj=hood.object("Veiled keeper hood",arm)
# Bind the new fabric to the existing Head bone, so the fabric follows the old clip.
modifier=hood_obj.modifiers.new("Existing head rig","ARMATURE")
modifier.object=arm
hood_obj.vertex_groups.new(name="Head").add(list(range(len(hood_obj.data.vertices))),1.0,"REPLACE")
keeper_nodes.update(keeper_details(MeshParts,arm))
keeper_nodes.add(hood_obj)
keeper_nodes.add(arm)
body.name = "Keeper | complete fitted body"
arm.name = "Keeper_FK"
keeper_base = empty("Temple keeper")
for node in keeper_nodes:
    if node.parent is None:
        node.parent = keeper_base
keeper_nodes.add(keeper_base)

paper_base = empty("Paper effigy")
paper_effigy(MeshParts,paper_base)
river_base = empty("River light")
lantern_spirit(MeshParts,river_base)

# Keep a second untouched fitted rig, then dress it specifically for the bridge innkeeper.
before = set(scene.objects)
bpy.ops.import_scene.gltf(filepath=str(innkeeper))
bridge_nodes = set(scene.objects)-before
bridge_rig = next(node for node in bridge_nodes if node.type=="ARMATURE")
bridge_body = next(node for node in bridge_nodes if node.name.startswith("Innkeeper | continuous full body"))
assert bridge_body.find_armature()==bridge_rig
bridge_rig.name = "Innkeeper original rig"
bridge_body.name = "Innkeeper | fitted bridge body"
for node in tuple(bridge_nodes):
    if node.name.startswith(("Low translucent shard","Sash long tapered tail","Sash wide tail","Blue reflection")):
        bridge_nodes.remove(node)
        bpy.data.objects.remove(node,do_unlink=True)
        continue
    if node.type == "MESH":
        for slot in node.material_slots:
            original = slot.material
            if "Tea-brown cloth" in original.name:
                base = original.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
                intensity = .5 * base[0] + .5 * base[1]
                slot.material = material("Weathered russet " + original.name,
                                         (.15+.50*intensity,.049+.25*intensity,.032+.17*intensity,1))
bridge_nodes.update(innkeeper_details(MeshParts,bridge_rig))
bridge_root = empty("Bridge innkeeper")
for node in bridge_nodes:
    if node.parent is None:
        node.parent=bridge_root
bridge_nodes.add(bridge_root)

for filename, root, animated in (
    ("temple-keeper-apparition",keeper_base,True),
    ("paper-effigy-apparition",paper_base,False),
    ("river-light-apparition",river_base,False),
    ("bridge-innkeeper-apparition",bridge_root,True),
):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [root,*root.children_recursive]:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(assets/(filename+".glb")),export_format="GLB",
                              use_selection=True,export_animations=animated,export_cameras=False,export_lights=False)
for root, x in ((paper_base,-2.63),(river_base,-.86),(keeper_base,.89),(bridge_root,2.63)):
    root.location.x=x
if reference:
    image=bpy.data.images.load(str(reference[0].resolve()))
    image.name="四魂造型设定"
    image.pack()
    board=bpy.data.objects.new("造型设定图",None)
    scene.collection.objects.link(board)
    board.empty_display_type="IMAGE"
    board.data=image
    board.empty_display_size=6.6
    board.location=(0,2.5,1.4)
    board.rotation_euler.x=math.pi/2
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(output),compress=True)
