"""Calibrate the retargeted action library gait to the game's in-place speed."""

import argparse
import json
from pathlib import Path
import statistics
import sys

import bpy
from mathutils import Vector

GAITS = {
    "run": {
        "end": 43, "contacts": {"L": (15, 26), "R": (35, 5)},
        "flat": {"L": (16, 23), "R": (38, 42)},
    },
    "walk": {
        # Root contact frame numbers come from source heel/toe motion and
        # the fitted shoe sole, including the low heel on approach.
        "end": 115, "contacts": {"L": (34, 92), "R": (90, 38)},
        "flat": {"L": (43, 78), "R": (97, 23)},
    },
}


def cycle_span(start, end, first, count):
    indices = [(frame - first) % count for frame in (start, end)]
    start, end = indices
    return [(start + offset) % count for offset in range((end - start) % count + 1)]


def sample_boots(boots, depsgraph):
    points = []
    for obj in boots:
        evaluated = obj.evaluated_get(depsgraph)
        points.extend(evaluated.matrix_world @ v.co for v in evaluated.data.vertices)
    return points


def lowest(points):
    return min(p.z for p in points)


def contact_delta(before, after):
    """Compare the same vertices near the support plane across two samples."""
    low_before, low_after = lowest(before), lowest(after)
    candidates = [
        (max(a.z - low_before, b.z - low_after), b - a)
        for a, b in zip(before, after, strict=True)
    ]
    closest = min(height for height, _ in candidates)
    deltas = [delta for height, delta in candidates if height < closest + .003]
    return sum(deltas, Vector()) / len(deltas)


def calibrate(samples, start, end, speed, clip):
    count = end - start
    gait = GAITS[clip]
    support = {side: cycle_span(*span, start, count) for side, span in gait["contacts"].items()}
    if clip == "run" and set(support["L"]) & set(support["R"]):
        raise ValueError("Expected A_run to alternate support with a flight phase")
    steps = []
    for side, span in gait["flat"].items():
        flat = cycle_span(*span, start, count)
        steps.extend(contact_delta(samples[side][a], samples[side][b]).y for a, b in zip(flat, flat[1:]))
    stride_step = statistics.median(steps)
    if not .005 < stride_step < .095:
        raise ValueError(f"Unexpected backward support travel: {stride_step:.4f} m")
    duration = stride_step * count / speed
    desired = Vector((0, stride_step, 0))
    foot_shifts = {side: {} for side in support}
    contributions = {}
    for side, frames in support.items():
        shifts = [Vector()]
        for a, b in zip(frames, frames[1:]):
            delta = contact_delta(samples[side][a], samples[side][b])
            shifts.append(shifts[-1] + desired - Vector((delta.x, delta.y, 0)))
        center = sum(shifts, Vector()) / len(shifts)
        for position, (index, shift) in enumerate(zip(frames, shifts)):
            correction = shift - center
            correction.z = -lowest(samples[side][index])
            foot_shifts[side][index] = correction
            weight = min((position + 1) / 6, (len(frames) - position) / 6, 1)
            contributions.setdefault(index, []).append((weight, correction))

    corrections = {}
    for index, row in contributions.items():
        shift = sum((offset * weight for weight, offset in row), Vector()) / sum(weight for weight, _ in row)
        shift.z = max(offset.z for _, offset in row)
        corrections[index] = shift

    # During flight, smoothly distribute the correction between the two supports.
    # A ground clamp addresses only boot penetration on the retargeted geometry.
    anchors = sorted(corrections)
    for a, b in zip(anchors, anchors[1:] + [anchors[0] + count]):
        for frame in range(a + 1, b):
            i = frame % count
            f = (frame - a) / (b - a)
            f = f * f * (3 - 2 * f)
            shift = corrections[a].lerp(corrections[b % count], f)
            shift.z = max(shift.z, -min(lowest(row[i]) for row in samples.values()))
            corrections[i] = shift

    offsets = {side: {} for side in support}
    if clip == "walk":
        for side, frames in support.items():
            residuals = offsets[side]
            for frame in frames:
                residuals[frame] = foot_shifts[side][frame] - corrections[frame]
            # Brief easing into swing prevents a pop after the weight transfer.
            for end_frame, direction in ((frames[0], -1), (frames[-1], 1)):
                for step in range(1, 6):
                    weight = 1 - step / 6
                    weight *= weight * (3 - 2 * weight)
                    residuals[(end_frame + step * direction) % count] = residuals[end_frame] * weight
            for frame, residual in residuals.items():
                if frame not in foot_shifts[side]:
                    residual.z = max(residual.z, -lowest(samples[side][frame]) - corrections[frame].z)

    summary = {
        "source_action": "A_" + clip, "source_fps": 60, "frames": [start, end],
        "target_speed_m_s": speed, "duration_s": duration,
        "support_frames_inclusive": gait["contacts"],
        "max_pelvis_correction_m": max(v.length for v in corrections.values()),
        "max_leg_contact_correction_m": max((v.length for row in offsets.values() for v in row.values()), default=0),
    }
    if summary["max_pelvis_correction_m"] > .09:
        raise ValueError(f"Ground calibration moved the source pose too far: {summary}")
    return corrections, offsets, summary


def verify_baked_support(samples, start, end, summary):
    count = end - start
    step = summary["duration_s"] * summary["target_speed_m_s"] / count
    desired = Vector((0, step, 0))
    stance_error = []
    support_clearance = []
    min_clearance = []
    for side, span in summary["support_frames_inclusive"].items():
        frames = cycle_span(*span, start, count)
        support_clearance.extend(abs(lowest(samples[side][f])) for f in frames)
        for a, b in zip(frames, frames[1:]):
            delta = contact_delta(samples[side][a], samples[side][b])
            stance_error.append((Vector((delta.x, delta.y, 0)) - desired).length)
        if max((a - b).length for a, b in zip(samples[side][0], samples[side][-1], strict=True)) > .001:
            raise ValueError(f"Calibrated {side} shoe does not close the loop")
        min_clearance.extend(lowest(points) for points in samples[side])
    summary.update(
        max_contact_slip_m_per_sample=max(stance_error),
        max_support_clearance_m=max(support_clearance),
        minimum_sole_clearance_m=min(min_clearance),
    )
    if max(stance_error) > .001 or max(support_clearance) > .001 or min(min_clearance) < -.001:
        raise ValueError(f"Calibrated gait failed the ground check: {summary}")


def solve_leg(rig, side, pose, root_shift, contact_shift):
    """Hold the source knee plane while solving the hip and knee to the corrected shoe."""
    names = [f"{joint}.{side}" for joint in ("Thigh", "Shin", "Foot", "Toes")]
    upper, lower, foot, toes = [pose[name].copy() for name in names]
    hip = upper.translation
    knee = lower.translation
    ankle = foot.translation
    upper_axis = knee - hip
    lower_axis = ankle - knee
    upper_length, lower_length = upper_axis.length, lower_axis.length
    target = ankle + contact_shift - hip
    distance = target.length
    if not abs(upper_length - lower_length) < distance < upper_length + lower_length:
        raise ValueError(f"{side} leg cannot reach the calibrated shoe at frame {bpy.context.scene.frame_current}")
    forward = target.normalized()
    bend = upper_axis - forward * upper_axis.dot(forward)
    if bend.length < 1e-6:
        raise ValueError(f"{side} leg lost its source knee plane")
    along = (upper_length**2 - lower_length**2 + distance**2) / (2 * distance)
    new_upper = forward * along + bend.normalized() * (upper_length**2 - along**2)**.5
    new_lower = target - new_upper
    upper = upper_axis.rotation_difference(new_upper).to_matrix().to_4x4() @ upper
    lower = lower_axis.rotation_difference(new_lower).to_matrix().to_4x4() @ lower
    upper.translation = hip + root_shift
    lower.translation = upper.translation + new_upper
    for matrix in (foot, toes):
        matrix.translation += root_shift + contact_shift
    for name, matrix in zip(names, (upper, lower, foot, toes)):
        joint = rig.pose.bones[name]
        source_rotation = joint.rotation_quaternion.copy()
        joint.matrix = matrix
        if joint.rotation_quaternion.dot(source_rotation) < 0:
            joint.rotation_quaternion.negate()
        bpy.context.view_layer.update()
        joint.keyframe_insert(data_path="location")
        joint.keyframe_insert(data_path="rotation_quaternion")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--speed", type=float, required=True)
    parser.add_argument("--clip", choices=GAITS, default="run")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if not 0 < args.speed < float("inf"):
        raise ValueError("Gait speed must be positive and finite")
    if args.output.resolve() == Path(bpy.data.filepath).resolve():
        raise ValueError("Write the calibrated action to a separate file")
    scene = bpy.context.scene
    rig = bpy.data.objects["Shen Zhao Retarget Trial"]
    action = bpy.data.actions["Trial A_" + args.clip]
    rig.animation_data.action = action
    start, end = map(round, action.frame_range)
    if (start, end) != (1, GAITS[args.clip]["end"]) or scene.render.fps != 60 or scene.render.fps_base != 1:
        raise ValueError("Unexpected sample range or frame rate for the selected catalog action")
    pelvis = rig.pose.bones["Pelvis"]
    boots = {
        side: [bpy.data.objects[f"{part} {side}"] for part in ("Oblique boot", "Thin heel and sole")]
        for side in ("R", "L")
    }
    samples = {side: [] for side in boots}
    locations, maps, leg_frames = [], [], []
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        depsgraph = bpy.context.evaluated_depsgraph_get()
        locations.append(pelvis.location.copy())
        parent = pelvis.parent
        basis = rig.matrix_world @ parent.matrix @ parent.bone.matrix_local.inverted() @ pelvis.bone.matrix_local
        maps.append(basis.to_3x3().inverted())
        if args.clip == "walk":
            leg_frames.append({bone.name: bone.matrix.copy() for bone in rig.pose.bones
                               if bone.name.split(".")[0] in {"Thigh", "Shin", "Foot", "Toes"}})
        for side, objects in boots.items():
            samples[side].append(sample_boots(objects, depsgraph))
    for side, row in samples.items():
        if max((a - b).length for a, b in zip(row[0], row[-1], strict=True)) > .001:
            raise ValueError(f"Retargeted {side} boot does not close the source loop")
    corrections, offsets, summary = calibrate(samples, start, end, args.speed, args.clip)
    to_rig = rig.matrix_world.to_3x3().inverted()
    for i, frame in enumerate(range(start, end + 1)):
        index = i % (end - start)
        shift = corrections[index]
        scene.frame_set(frame)
        pelvis.location = locations[i] + maps[i] @ shift
        pelvis.keyframe_insert(data_path="location", frame=frame)
        for side in boots:
            residual = offsets[side].get(index)
            if residual is not None and residual.length > 1e-6:
                solve_leg(rig, side, leg_frames[i], to_rig @ shift, to_rig @ residual)
    for curve in action.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    baked = {side: [] for side in boots}
    for frame in range(start, end + 1):
        scene.frame_set(frame)
        depsgraph = bpy.context.evaluated_depsgraph_get()
        for side, objects in boots.items():
            baked[side].append(sample_boots(objects, depsgraph))
    verify_baked_support(baked, start, end, summary)
    scene["Gui Deng Town Locomotion Calibration"] = json.dumps(summary)
    scene.frame_set(start)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.output))
    args.output.with_suffix(".json").write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
