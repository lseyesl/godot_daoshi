"""Contact sheets rendered from re-imported models. Object labels are stable IDs."""
import bpy as B
from mathutils import Vector, Matrix
from math import radians, ceil, pi
from pathlib import Path
import os,sys
out=Path(os.environ["RECAST_DIR"]).resolve()/"models"
titles={"buildings":"建筑与暮鼓","wildlife":"山镇生灵","lake":"回水湖乌篷船","town-kit":"街市与客栈","east-bank-kit":"东岸与市井器物","ruined-temple-kit":"旧寺构件","temple-hillside":"山坡与竹林","trees":"林木层级","furniture":"家具与灯具","keepsakes":"住户陈设","streets":"街屋屋面与檐廊","joinery":"门窗与活动部件","paper-effigy-apparition":"折纸异象","river-light-apparition":"河灯异象","selection":"器物选集"}

def ink(color):
    m=B.data.materials.new("paint")
    m.use_nodes=True
    tree=m.node_tree
    e=tree.nodes.new("ShaderNodeEmission")
    e.inputs[0].default_value=(*color,1)
    tree.links.new(e.outputs[0],tree.nodes.get("Material Output").inputs[0])
    return m

def text(s,x,z,h,m):
    d=B.data.curves.new("label","FONT")
    d.align_x="CENTER"
    d.align_y="CENTER"
    d.body=s
    d.font=font
    d.size=h
    t=B.data.objects.new("label",d)
    sc.collection.objects.link(t)
    t.location=(x,-2,z)
    t.rotation_euler.x=pi/2
    d.materials.append(m)

def board(name):
    global sc,font
    B.ops.wm.read_factory_settings(use_empty=True)
    font=B.data.fonts.load(os.environ.get("RECAST_FONT", str(Path(__file__).resolve().parents[3] / "prototypes/gui_deng_town/assets/type/traveller.otf")))
    sc=B.context.scene
    sc.render.engine="CYCLES"
    sc.cycles.samples=3
    sc.cycles.use_denoising=True
    sc.world=B.data.worlds.new("Sky")
    sc.world.color=(.7,.72,.74)
    picks="lantern vase prop_woven_basket prop_ceramic_jar prop_wash_basin barrel prop_handcart prop_oil_lamp temple_stone_lantern temple_censer temple_bronze_bell temple_well".split()
    for pack in (["town-kit","east-bank-kit","ruined-temple-kit"] if name=="selection" else [name]):
        B.ops.import_scene.gltf(filepath=str(out/(pack+".glb")))
    seen=set()
    subjects=[]
    for obj in list(sc.objects):
        if obj.type!="MESH" or obj.data in seen or obj.name.startswith("Collision_") or (name=="selection" and obj.name not in picks):
            obj.hide_render=True
            continue
        seen.add(obj.data)
        subjects.append(obj)
    subjects.sort(key=lambda o:picks.index(o.name) if name=="selection" else o.name)
    n=len(subjects)
    cols=min(n,4 if n<=24 else 7)
    rows=ceil(n/cols)
    width=2*cols+.4
    height=rows*1.94+1.15
    px=380 if n<=24 else 265
    sc.render.resolution_percentage=100
    sc.render.resolution_x=int(width*px/2)
    sc.render.resolution_y=int(height*px/2)
    sc.view_settings.view_transform="Standard"
    black=ink((.055,.048,.046))
    red=ink((.39,.055,.036))
    B.ops.mesh.primitive_plane_add(size=30,location=(0,2,0),rotation=(pi/2,0,0))
    B.context.object.data.materials.append(ink((.85,.80,.70)))
    text("归 灯 镇    /    "+titles[name],0,height/2-.49,.385,red)
    for i,o in enumerate(subjects):
        x=2*(i%cols)-(cols-1)
        z=height/2-1.75-(i//cols)*1.94
        o.parent=None
        pitch=31 if o.name in ("ledger","letter","street","earth") or "Ground" in o.name else 17
        yaw=153 if o.name.startswith(("shuttered","paper_workshop","night_watch")) else -27
        rot=Matrix.Rotation(radians(pitch),4,"X") @ Matrix.Rotation(radians(yaw),4,"Z")
        coords=[rot @ Vector(p) for p in o.bound_box]
        low=Vector([min(p[k] for p in coords) for k in range(3)])
        high=Vector([max(p[k] for p in coords) for k in range(3)])
        scale=min(1.79/(high.x-low.x),1.48/(high.z-low.z))
        o.matrix_world=Matrix.Translation((x,0,z)) @ Matrix.Scale(scale,4) @ Matrix.Translation(-(high+low)/2) @ rot
        text(o.name,x,z-.842,min(.142,3.6/len(o.name)),black)
    B.ops.object.light_add(type="SUN",rotation=(.52,-.55,-.2))
    B.context.object.data.energy=2.25
    B.context.object.data.angle=.42
    B.ops.object.camera_add(location=(0,-35,0),rotation=(pi/2,0,0))
    sc.camera=B.context.object
    sc.camera.data.type="ORTHO"
    sc.camera.data.ortho_scale=max(width,height)
    sc.render.filepath=str(out/(name+".png"))
    B.ops.render.render(write_still=True)

for name in sys.argv[sys.argv.index("--")+1:]:
    board(name)
