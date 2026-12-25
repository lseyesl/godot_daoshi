"""Second-pass environment rebuild. Preserve asset names, bases and mating dimensions."""
import os, sys, json, re
from pathlib import Path
from math import sin, cos, pi
import numpy as np
import bpy as B
import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent.resolve()))
sys.dont_write_bytecode = True
import craft

work = Path(os.environ["RECAST_DIR"]).resolve()
out = work / "models"
B.context.preferences.filepaths.save_version = 0


def points(mesh):
    arr = np.empty(len(mesh.vertices)*3, dtype="f")
    mesh.vertices.foreach_get("co",arr)
    return arr.reshape(-1,3)


def fit(mesh, lo, hi):
    p = points(mesh)
    p = lo + (p-p.min(0))*(hi-lo)/np.maximum(1e-7,np.ptp(p,axis=0))
    assert np.isfinite(p).all()
    mesh.vertices.foreach_set("co",np.ascontiguousarray(p,dtype="f").ravel())
    mesh.update()


def dye(mesh, family):
    # A single colour layer, preserving authored vertex paint and UV channels.
    layer = mesh.color_attributes.active_color
    if layer is None:
        layer = mesh.color_attributes.new(name="Color",type="FLOAT_COLOR",domain="POINT")
        rgba = np.ones((len(mesh.vertices),4),dtype="f")
    else:
        rgba = np.empty(len(layer.data)*4,dtype="f")
        layer.data.foreach_get("color",rgba)
        rgba = rgba.reshape(-1,4)
    p = points(mesh)
    if layer.domain=="CORNER":
        idx = np.empty(len(mesh.loops),dtype="i")
        mesh.loops.foreach_get("vertex_index",idx)
        p = p[idx]
    x,y,z = p.T
    h = (z-z.min())/max(.001,np.ptp(z))
    grain = np.sin(23*x+9*y+np.sin(z*6))*np.cos(y*17+z*3)
    # Grain follows the long axis. Fade the end grain into the oiled edge.
    along = p[:,np.argmax(np.ptp(p,axis=0))]
    line = np.sin((x+y+z-along)*86+2*np.sin(along*4.1)+.3*grain)
    if family == "grove":
        tone = [.67+.39*h,.74+.34*h,.75+.18*h]
    elif family == "earth":
        tone = [.84+.10*grain,.91+.066*grain,.86+.055*grain]
    elif family == "light":
        tone = [.93+.07*h,.78+.20*h,.69+.3*h]
    else:
        tone = [.89+.12*h+.04*grain+.042*line,.85+.14*h+.034*grain+.034*line,.8+.17*h+.03*grain+.025*line]
    rgba[:,:3] = np.clip(rgba[:,:3]*np.stack(tone,axis=1),0,1)
    layer.data.foreach_set("color",rgba.ravel())


def carve(o, pack):
    me = o.data
    name = o.name.lower()
    p = points(me)
    lo,hi = p.min(0),p.max(0)
    n = len(me.polygons)
    family = "joinery"
    if name.startswith("collision_"):
        return "collision",n,n
    elif craft.make(o):
        family = "turned"
    else:
        green = pack=="trees" or re.search("grass|ivy|tree|bamboo|understory|flower|reeds|weeds",name)
        wild = re.search("ground|stone|rubble|earth|trail$|paving|water|river$|puddle|bank$|alley|^street$|rock",name)
        paper = "apparition" in pack or name in ["letter","prop_shop_banner","tea_valance"]
        bm = bmesh.new()
        bm.from_mesh(me)
        if pack == "wildlife":
            family = "animal"
            # Keep appendage anchors together. A single continuous field also
            # moves all coincident vertices on the pigment and UV boundaries.
            size = np.maximum(hi-lo,1e-5)
            extent = max(size)
            edges = [e for e in bm.edges if e.calc_length() > extent*.09]
            if edges:
                bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
            for v in bm.verts:
                x,y,z = (np.asarray(v.co)-lo)/size
                mid = sin(pi*y)
                v.co.x += (x-.5)*size[0]*mid*(.11 if name in ("cat","rat","frog") else .056)
                v.co.z += size[2]*mid*.036*cos(pi*(x-.5))
                if name in ("snake","fish"):
                    v.co.x += size[0]*.09*sin(2*pi*y)
        elif name == "bridge_span":
            # The seven footprint rays use the walkable facets directly.
            # Recut the abutment courses, leaving all tread edges untouched.
            family = "earth"
            edges = [e for e in bm.edges if e.calc_length() > .35 and
                     all(v.co.z < .0 for v in e.verts)]
            if edges:
                bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
            for v in bm.verts:
                x,y,z=v.co
                if lo[2]+.02 < z < -.03:
                    v.co.z += .003*sin(5*x+8*y)
        elif green:
            family = "grove"
            # Sweep the upper crown leeward, keep the base and existing LOD budgets.
            phase = sum(map(ord,name.split("_lod")[0]))*.37
            for v in bm.verts:
                x,y,z = v.co
                h = (z-lo[2])/max(.01,hi[2]-lo[2])
                move = h*h*min(.095,(hi[2]-lo[2])*.028)
                v.co.x += move*(.63+sin(phase+1.2*z+.4*y))
                v.co.y += move*.58*cos(phase+1.4*x+.7*z)
                v.co.z += move*.23*sin(2.7*x-3.4*y)
        elif wild or paper:
            family = "earth" if wild else "light"
            # Redistribute broad facets into irregular shallow folds or cut stone.
            edges = [e for e in bm.edges if e.calc_length()>(.046 if paper else .69)]
            if len(edges)>2500:
                edges = edges[::max(2,len(edges)//1800)]
            if edges:
                bmesh.ops.subdivide_edges(bm,edges=edges,cuts=1,use_grid_fill=True)
            for v in bm.verts:
                x,y,z = v.co
                if paper:
                    v.co.y += min(.006,(hi[1]-lo[1])*.042)*sin(22*x+7*z)
                    v.co.x += min(.008,(hi[0]-lo[0])*.027)*sin(z*19+y*6)
                else:
                    v.co.z += min(.004,(hi[2]-lo[2])*.019)*sin(x*6.7+y*4.6)*cos(y*2.9-x*3.1)
        else:
            # Recover coplanar panels and use the hard boundaries to cut small arrises.
            bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000005)
            bm.normal_update()
            seams = [e for e in bm.edges if e.is_manifold and e.calc_face_angle()<.0005
                     and len(e.link_faces[0].verts)==3 and len(e.link_faces[1].verts)==3
                     and e.link_faces[0].material_index==e.link_faces[1].material_index]
            if seams:
                bmesh.ops.dissolve_edges(bm,edges=seams,use_verts=False)
            bm.normal_update()
            limit = max(.001,min(.008,max(hi-lo)*.003))
            edges = [e for e in bm.edges if e.is_manifold and e.is_contiguous and
                     e.calc_length()>limit*6 and .61<e.calc_face_angle()<2.4]
            edges.sort(key=lambda e:-e.calc_length())
            edges = edges[:max(8,min(440,n//10))]
            if edges:
                bmesh.ops.bevel(bm,geom=edges,offset=limit,segments=1,affect="EDGES",
                                 clamp_overlap=True,loop_slide=True)
            else:
                for v in bm.verts:
                    v.co.y += limit*.18*sin(13*v.co.x+7*v.co.z)
        bm.to_mesh(me)
        bm.free()
    # Strip zero-area faces at revolved poles and collapsed bevel ends.
    bm = bmesh.new()
    bm.from_mesh(me)
    invalid = [f for f in bm.faces if f.calc_area() < 1e-12]
    if invalid:
        bmesh.ops.delete(bm, geom=invalid, context='FACES')
        bm.to_mesh(me)
    bm.free()
    fit(me,lo,hi)
    dye(me,family)
    me.calc_loop_triangles()
    return family,n,len(me.loop_triangles)


def process(path):
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(path),merge_vertices=False)
    records = {}
    shared = {}
    for o in B.context.scene.objects:
        if o.type!="MESH":
            continue
        if o.data not in shared:
            shared[o.data] = carve(o,path.stem)
            records[o.name] = shared[o.data]
    B.context.view_layer.update()
    print("BUILT",path.stem,len(records),flush=True)
    (out/(path.stem+".json")).write_text(json.dumps(records,indent=2))
    B.context.preferences.filepaths.save_version = 0
    B.ops.wm.save_as_mainfile(filepath=str(out/(path.stem+".blend")),compress=True)
    B.ops.export_scene.gltf(filepath=str(out/path.name),export_format="GLB",
        export_animations=False,export_extras=True,export_all_vertex_colors=True,
        export_vertex_color="ACTIVE",export_attributes=True)


for pack in sys.argv[sys.argv.index("--")+1:]:
    process(work/"input"/(pack+".glb"))
