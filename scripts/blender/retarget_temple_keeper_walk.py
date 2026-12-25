"""Bake the existing temple sighting walk onto the approved 24-bone keeper."""
from pathlib import Path
import sys
import bpy
from mathutils import Quaternion,Vector

keeper_source, walk_source, output = map(
    Path, sys.argv[sys.argv.index('--')+1:]
)
bpy.ops.wm.open_mainfile(filepath=str(keeper_source.resolve()),load_ui=False,use_scripts=False)
scene=bpy.context.scene
target=next(o for o in scene.objects if o.type=='ARMATURE')
mesh=[o for o in scene.objects if o.type=='MESH']
old_objects=set(scene.objects)
scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=str(walk_source.resolve()),import_pack_images=True)
source=next(o for o in scene.objects if o not in old_objects and o.type=='ARMATURE' and
            'Hips' in o.pose.bones and o.animation_data and o.animation_data.action)
action=source.animation_data.action
source.animation_data.action=action
for track in source.animation_data.nla_tracks:
    track.mute=True
assert action is not None
correspondence={'root':'Root','pelvis':'Hips','spine':'Spine','chest':'UpperChest','neck':'Neck','head':'Head'}
for letter,side in [('L','Left'),('R','Right')]:
    correspondence.update({f'{small}.{letter}':f'{side}{large}' for small,large in
      [('clavicle','Shoulder'),('upper_arm','UpperArm'),('forearm','LowerArm'),
       ('hand','Hand'),('fingers','MiddleProximal'),('thigh','UpperLeg'),
       ('shin','LowerLeg'),('foot','Foot'),('toes','Toes')]})
assert len(correspondence)==len(target.pose.bones)==24
rest_src={b.name:(source.matrix_world@b.matrix_local).to_quaternion() for b in source.data.bones}
rest_target={b.name:b.matrix_local.to_quaternion() for b in target.data.bones}
local_tgt=target.matrix_world.to_quaternion()
src_hips=(source.matrix_world@source.data.bones['Hips'].head_local)
bpy.context.scene.render.fps=30
start,end=map(round,action.frame_range)
print('source',source.name,'clip',action.name,'range',start,end,flush=True)
target.animation_data_create()
clip=bpy.data.actions.new('KeeperWalk')
target.animation_data.action=clip
# The source glTF importer uses the active scene FPS. Key every frame.
old_root_basis=target.data.bones['pelvis'].matrix_local.to_3x3()
mapping_order=list(target.pose.bones)
q_identity=Quaternion((1,0,0,0))
previous={}
def posed_rotation(depsgraph, f):
    source_pose=source.evaluated_get(depsgraph)
    world={}
    for bone in mapping_order:
        name=bone.name
        src_name=correspondence[name]
        pose_rot=(source_pose.matrix_world@source_pose.pose.bones[src_name].matrix).to_quaternion()
        delta=pose_rot @ rest_src[src_name].inverted()
        delta.make_compatible(q_identity)
        dose=0. if name=='root' else .56 if name.startswith(('thigh','shin','foot','toes')) else .60
        world[name]=local_tgt.inverted()@q_identity.slerp(delta,dose)@local_tgt@rest_target[name]
    for bone in mapping_order:
        name=bone.name
        if bone.parent:
            rest_relative=rest_target[bone.parent.name].inverted()@rest_target[name]
            pose_relative=world[bone.parent.name].inverted()@world[name]
        else:
            rest_relative=rest_target[name]
            pose_relative=world[name]
        q=rest_relative.inverted()@pose_relative
        if name in previous:q.make_compatible(previous[name])
        previous[name]=q.copy()
        bone.rotation_mode='QUATERNION'
        bone.rotation_quaternion=q
        bone.keyframe_insert('rotation_quaternion',frame=f)
    hips=(source_pose.matrix_world@source_pose.pose.bones['Hips'].head)
    shift=Vector((0.,0.,max(-.025,min(.015,(hips.z-src_hips.z)*.35))))
    target.pose.bones['pelvis'].location=old_root_basis.inverted()@shift
    target.pose.bones['pelvis'].keyframe_insert('location',frame=f)

for i,frame in enumerate(range(start,end+1)):
    scene.frame_set(frame)
    posed_rotation(bpy.context.evaluated_depsgraph_get(),i+1)
for o in list(scene.objects):
    if o not in old_objects:
        bpy.data.objects.remove(o,do_unlink=True)
scene.frame_start=1
scene.frame_end=end-start+1
# Retain the existing unposed bind geometry in the exported scene.
scene.frame_set(1)
bpy.ops.object.select_all(action='DESELECT')
target.select_set(True)
for o in mesh:o.select_set(True)
bpy.context.view_layer.objects.active=target
bpy.ops.export_scene.gltf(filepath=str(output.resolve()),use_selection=True,
    export_format='GLB',export_animation_mode='ACTIVE_ACTIONS',export_animations=True,
    export_rest_position_armature=True,export_cameras=False,export_lights=False)
