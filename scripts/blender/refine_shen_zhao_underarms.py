"""Rebind the fitted body and sewn sleeves at Shen Zhao's underarms."""

from collections import deque
from math import copysign

import bpy
from mathutils import Matrix, Vector


def smoothstep(value):
    value = max(0.0, min(1.0, value))
    return value * value * (3 - 2 * value)


def lower_arm_component(mesh, points, side, top):
    """Find the sleeve or bare arm below the first joined armhole row."""
    eligible = {
        i for i, point in enumerate(points)
        if .88 < point.z < top and point.x * side > 0
    }
    neighbors = {i: [] for i in eligible}
    for edge in mesh.edges:
        a, b = edge.vertices
        if a in eligible and b in eligible:
            neighbors[a].append(b)
            neighbors[b].append(a)

    distal = max(eligible, key=lambda i: points[i].x * side)
    arm = {distal}
    pending = deque(arm)
    while pending:
        for index in neighbors[pending.popleft()]:
            if index not in arm:
                arm.add(index)
                pending.append(index)
    if len(arm) < 75 or min(points[i].x * side for i in arm) < .115:
        raise ValueError(f"Underarm component on {mesh.name} extends beyond the fitted arm")
    return arm


def set_weights(obj, vertex, target, influence):
    groups = obj.vertex_groups
    original = {groups[a.group].name: a.weight for a in vertex.groups}
    weights = {}
    for name in sorted(original.keys() | target.keys()):
        initial = original.get(name, 0)
        weights[name] = initial + (target.get(name, 0) - initial) * influence
    strongest = sorted(weights.items(), key=lambda item: -item[1])[:4]
    kept = [(name, weight) for name, weight in strongest if weight > .0001]
    total = sum(weight for _, weight in kept)
    for name in original:
        groups[name].remove([vertex.index])
    for name, weight in kept:
        group = groups.get(name) or groups.new(name=name)
        group.add([vertex.index], weight / total, "REPLACE")


def refine_underarms(rig, body, robe, tunic):
    for mesh_obj, cut in ((body, 1.270), (robe, 1.290)):
        to_rig = rig.matrix_world.inverted() @ mesh_obj.matrix_world
        points = [to_rig @ vertex.co for vertex in mesh_obj.data.vertices]
        for side, direction in (("R", -1), ("L", 1)):
            upper = f"UpperArm.{side}"
            lower = f"Forearm.{side}"
            origin = rig.data.bones[upper].head_local
            elbow = rig.data.bones[lower].head_local
            wrist = rig.data.bones[f"Hand.{side}"].head_local
            axis = (wrist - origin).normalized()
            arm = lower_arm_component(mesh_obj.data, points, direction, cut)
            for index in arm:
                point = points[index]
                # Hand and cuff shapes are already fitted; taper into their
                # existing bind at the wrist rather than overriding fingers.
                wrist_fade = smoothstep((point.z - .935) / .094)
                join_hold = .28 if mesh_obj == body else .58
                join_fade = 1 - join_hold * smoothstep((point.z - (cut - .038)) / .038)
                influence = wrist_fade * join_fade
                if influence < .001:
                    continue
                forearm_fraction = smoothstep(((point - elbow).dot(axis) + .075) / .15)
                set_weights(mesh_obj, mesh_obj.data.vertices[index], {
                    upper: 1 - forearm_fraction,
                    lower: forearm_fraction,
                }, influence)
            print(f"{mesh_obj.name}: isolated {len(arm)} {side} arm vertices")

    # The lowest armhole row was shaped nearly level with the waist in
    # the sewn robe. Lift it into the chest and fade the edit around the
    # side seam. Use a smaller lift on the fitted body under the armhole.
    for mesh_obj, center_z, radius_z, lift in (
        (robe, 1.200, .067, .054),
        (body, 1.278, .055, .020),
    ):
        to_rig = rig.matrix_world.inverted() @ mesh_obj.matrix_world
        to_mesh = to_rig.inverted()
        for vertex in mesh_obj.data.vertices:
            point = to_rig @ vertex.co
            side = smoothstep((abs(point.x) - .082) / .036)
            side *= 1 - smoothstep((abs(point.x) - .130) / .037)
            depth = 1 - smoothstep((abs(point.y - .013) - .030) / .045)
            height = 1 - smoothstep(abs(point.z - center_z) / radius_z)
            influence = side * depth * height
            if influence > .0001:
                point += influence * Vector((-copysign(.006, point.x), 0, lift))
                vertex.co = to_mesh @ point
        mesh_obj.data.update()

    # The innermost tunic ends at the rib cage. Tuck its flared flanks
    # beneath the robe without altering the visible crossing collar.
    to_rig = rig.matrix_world.inverted() @ tunic.matrix_world
    to_mesh = to_rig.inverted()
    for vertex in tunic.data.vertices:
        point = to_rig @ vertex.co
        flare = max(0, abs(point.x) - .130)
        height = smoothstep((point.z - 1.055) / .083)
        height *= 1 - smoothstep((point.z - 1.243) / .086)
        if flare * height > .0001:
            point.x -= copysign(flare * .86 * height, point.x)
            vertex.co = to_mesh @ point
    tunic.data.update()


def store_t_pose(rig, animated):
    """Save an editable T Pose on the existing controls for underarm review."""
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    for side, direction in (("R", -1), ("L", 1)):
        axis = Vector((direction, 0, 0))
        for part in ("UpperArm", "Forearm", "Hand"):
            bone = rig.pose.bones[f"CTRL-{part}.{side}"]
            head = bone.head.copy()
            swing = (bone.tail - head).normalized().rotation_difference(axis)
            matrix = swing.to_matrix().to_4x4() @ bone.matrix
            matrix.translation = head
            bone.matrix = matrix
            bpy.context.view_layer.update()
            if (bone.tail - bone.head).normalized().dot(axis) < .99999:
                raise ValueError(f"{bone.name} did not reach the T Pose")

    action = bpy.data.actions.new("T Pose · underarm review")
    action.use_fake_user = True
    rig.animation_data.action = action
    for name in animated:
        bone = rig.pose.bones[name]
        bone.keyframe_insert(data_path="location", frame=1, group=name)
        bone.keyframe_insert(data_path="rotation_euler", frame=1, group=name)
    bpy.context.scene.frame_set(1)


def fit_bare_upper_arm_volume(rig, body):
    """Fit the deltoid to the horizontal arm axis and carry the edit into the bind mesh."""
    bpy.context.view_layer.update()
    posed_rig = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    to_rig = rig.matrix_world.inverted() @ body.matrix_world
    to_body = to_rig.inverted()
    skin = {
        bone.name: posed_rig.pose.bones[bone.name].matrix @ bone.matrix_local.inverted()
        for bone in rig.data.bones if bone.use_deform
    }
    zero = Matrix(((0, 0, 0, 0),) * 4)
    count = 0
    for vertex in body.data.vertices:
        rest = to_rig @ vertex.co
        if not (1.221 < rest.z < 1.446 and .110 < abs(rest.x) < .212):
            continue
        groups = {body.vertex_groups[a.group].name: a.weight for a in vertex.groups}
        transform = sum((skin[name] * weight for name, weight in groups.items()), zero)
        point = transform @ rest
        # Raise the underside more than the shoulder cap near the
        # sleeve opening. Fade into the chest and the distal upper arm.
        reach = abs(point.x)
        inner = smoothstep((reach - .103) / .052)
        outer = 1 - smoothstep((reach - .163) / .171)
        height = smoothstep((point.z - 1.247) / .052)
        cap = 1 - .43 * smoothstep((point.z - 1.382) / .061)
        lift = .057 * inner * outer * height * cap
        if lift > .0001:
            # Recover clearance at the front of the sleeve and shoulder
            # patch after lifting the skin. The back retains its volume.
            front = 1 - smoothstep((point.y + .010) / .035)
            inset = .020 * inner * outer * height * front
            correction = transform.to_3x3().inverted() @ Vector((0, inset, lift))
            vertex.co = to_body @ (rest + correction)
            count += 1
    body.data.update()
    print(f"{body.name}: adjusted {count} vertices around the upper arm")
