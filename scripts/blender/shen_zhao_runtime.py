"""Shared bake from evaluated control poses to a temporary deform rig."""
import bpy


def export_hero(scene, rig, meshes, body, frames, destination):
    runtime = rig.copy()
    runtime.data = rig.data.copy()
    runtime.name = "Shen Zhao Locomotion"
    runtime.animation_data_clear()
    scene.collection.objects.link(runtime)
    bpy.ops.object.select_all(action="DESELECT")
    runtime.select_set(True)
    bpy.context.view_layer.objects.active = runtime
    for p in runtime.pose.bones:
        for c in list(p.constraints):
            p.constraints.remove(c)
    bpy.ops.object.mode_set(mode="EDIT")
    for eb in list(runtime.data.edit_bones):
        if not eb.use_deform:
            runtime.data.edit_bones.remove(eb)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in runtime.pose.bones:
        p.rotation_mode = "QUATERNION"

    stash = runtime.animation_data_create()
    for clip, samples in frames.items():
        action = bpy.data.actions.new(clip)
        stash.action = action
        previous = {}
        for f, sample in enumerate(samples, 1):
            for p in runtime.pose.bones:
                extra = {}
                if p.parent:
                    extra = {
                        "parent_matrix": sample[p.parent.name],
                        "parent_matrix_local": p.parent.bone.matrix_local,
                    }
                basis = p.bone.convert_local_to_pose(
                    sample[p.name], p.bone.matrix_local, invert=True, **extra
                )
                loc, quat, scale = basis.decompose()
                if p.name in previous and previous[p.name].dot(quat) < 0:
                    quat.negate()
                previous[p.name] = quat.copy()
                p.location = loc
                p.rotation_quaternion = quat
                p.scale = (1, 1, 1)
                for channel in ("location", "rotation_quaternion"):
                    p.keyframe_insert(data_path=channel, frame=f, group=p.name)
        for fcurve in action.fcurves:
            for key in fcurve.keyframe_points:
                key.interpolation = "LINEAR"
        stash.action = None
        track = stash.nla_tracks.new()
        track.name = clip
        strip = track.strips.new(clip, 1, action)
        strip.name = clip
        strip.extrapolation = "NOTHING"

    export_collection = bpy.data.collections.new("Temporary locomotion export")
    scene.collection.children.link(export_collection)
    groups = {"Character": [], "Bell": [], "TalismanPouch": []}
    bell = ("Left bell", "Left hip", "Bell clapper", "Clapper pin")
    pouch = (
        "Right hip",
        "Pouch",
        "Visible talisman",
        "Simple charm",
        "Cinnabar",
        "Tied cord",
    )
    for ob in meshes:
        clone = ob.copy()
        clone.data = ob.data.copy()
        # Join groups by UV layer name. The body already uses UVMap as
        # the second channel alongside Painted atlas on the tunic.
        uv = clone.data.uv_layers
        if "Cloth metres" in uv:
            uv["Cloth metres"].name = "UVMap"
        export_collection.objects.link(clone)
        world = ob.matrix_world.copy()
        clone.parent = runtime
        clone.matrix_world = world
        for modifier in clone.modifiers:
            if modifier.type == "ARMATURE":
                modifier.object = runtime
        group = (
            "Bell"
            if ob.name.startswith(bell)
            else "TalismanPouch"
            if ob.name.startswith(pouch)
            else "Character"
        )
        groups[group].append(clone)
    exported = []
    for name, row in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for ob in row:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = row[0]
        bpy.ops.object.join()
        out = bpy.context.object
        out.name = name
        if len(out.data.uv_layers) > 2:
            raise ValueError(f"{name}: extra UV channels break ritual grip mesh copies")
        exported.append(out)
        if name == "Character":
            for key in (
                "Body library",
                "Hand credit",
                "Hand source",
                "Hand license",
                "Changes",
            ):
                out[key] = body[key]

    bpy.ops.object.select_all(action="DESELECT")
    runtime.select_set(True)
    bpy.context.view_layer.objects.active = runtime
    for ob in exported:
        ob.select_set(True)
    scene.frame_end = max(map(len, frames.values()))
    bpy.ops.export_scene.gltf(
        filepath=str(destination),
        export_vertex_color="MATERIAL", export_all_vertex_colors=False,
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_anim_slide_to_zero=True,
        export_optimize_animation_size=True,
        export_rest_position_armature=True,
        export_def_bones=True,
        export_skins=True,
        export_all_influences=False,
        export_extras=True,
    )
