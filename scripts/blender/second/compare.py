"""Orthographic front/back renders in the coordinate system of the concept sheets."""
from pathlib import Path
import os,sys
import bpy as B
from math import pi
from mathutils import Matrix,Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from profiles import P

w=Path(os.environ["RECAST_DIR"]).resolve()
args=sys.argv[sys.argv.index("--")+1:]
source=w.parent/"v05" if args[0]=="before" else w
for key in args[1:]:
    p=P[key]
    sole=1003 if key=="trader" else p.sole
    unit=p.height/(sole-p.skull)
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(source/"models"/(key+".glb")))
    sc=B.context.scene
    roots=[o for o in sc.objects if o.parent is None]
    B.ops.object.select_all(action='SELECT')
    B.ops.object.duplicate(linked=True)
    for o in B.context.selected_objects:
        if not o.parent:
            o.matrix_world=Matrix.Translation((unit*270,0,0)) @ Matrix.Rotation(pi,4,'Z') @ o.matrix_world
    for o in roots:
        o.location.x-=unit*270
    sc.render.engine='CYCLES'
    sc.cycles.samples=3
    sc.cycles.use_denoising=True
    sc.render.film_transparent=True
    sc.render.resolution_x=1080
    sc.render.resolution_y=1024
    sc.render.resolution_percentage=100
    sc.view_settings.view_transform="Standard"
    sc.world=B.data.worlds.new("Fill")
    sc.world.color=(.61,.61,.61)
    B.ops.object.camera_add(location=(0,-6,unit*(sole-512)),rotation=(pi/2,0,0))
    sc.camera=B.context.object
    sc.camera.data.type="ORTHO"
    sc.camera.data.ortho_scale=1080*unit
    for x,y,z,e in [(-3,-4,4,345),(4,-3,2,190),(.4,2,4,250)]:
        B.ops.object.light_add(type="AREA",location=(x,y,z))
        o=B.context.object
        o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat("-Z","Y").to_euler()
        o.data.energy=e
        o.data.size=4
    sc.render.filepath=str(w/args[0]/(key+".png"))
    B.ops.render.render(write_still=True)
