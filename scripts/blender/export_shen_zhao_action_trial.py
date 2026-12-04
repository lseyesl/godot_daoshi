"""Export the three isolated trial actions for Godot import testing."""

import json
import sys

import bpy

scene = bpy.context.scene
rig = bpy.data.objects["Shen Zhao Retarget Trial"]
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
for obj in bpy.data.collections["Shen Zhao | low poly"].objects:
    obj.select_set(True)
rig.animation_data.action = None
for name, action in json.loads(scene["Retarget motions"]).items():
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 1, bpy.data.actions[action])
    strip.name = name
    strip.extrapolation = "NOTHING"
bpy.ops.export_scene.gltf(
    filepath=sys.argv[-1],
    export_format="GLB",
    use_selection=True,
    export_animation_mode="NLA_TRACKS",
    export_anim_slide_to_zero=True,
    export_def_bones=True,
)
