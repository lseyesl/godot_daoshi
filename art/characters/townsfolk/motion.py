"""Looping rest-relative actions. Blender +Z up, -Y forward."""

from math import cos, sin, pi
import bpy
import gnm_drape as drape
from mathutils import Euler, Vector

# Duration, lifted arm, upper arm, elbow, inward sweep, gaze yaw and pitch.
GESTURES = {
    "scholar": (112, "R", 16, 72, 35, -12, -26),
    "physician": (132, "R", 4, 87, 45, -14, -13),
    "butcher": (100, "L", 12, 52, 10, 25, -20),
    "elder": (144, "L", 9, 74, 28, 21, -10),
    "trader": (96, "R", 18, 56, 25, -17, -22),
    "embroiderer": (120, "L", 21, 67, 30, 9, -24),
}


def dress_weights(rig, role):
    cloth = bpy.data.objects["Costume_" + role]

    def group(name):
        return cloth.vertex_groups.get(name) or cloth.vertex_groups.new(name=name)

    for v in cloth.data.vertices:
        x, y, z = v.co
        bone = cloth.vertex_groups[v.groups[0].group].name
        weights = {}
        if role in ("scholar","butcher") and bone == "pelvis" and z < 0.068:
            # Broad central fold, stronger leg response at the two edges.
            amount = min(1, (0.068 - z) / (0.145 if role=="butcher" else 0.225))
            left = max(0, min(1, 0.5 + x / (0.080 if role=="butcher" else 0.116)))
            calf = max(0, min(0.86, (-z - 0.20) / 0.23))
            if role == "scholar":
                calf = max(0, min(1, (-z - .19) / .15))
            if role == "butcher":
                calf = 0
            weights["pelvis"] = 1 - amount
            for side, w in (("L", left), ("R", 1 - left)):
                weights["thigh." + side] = amount * w * (1 - calf)
                weights["shin." + side] = amount * w * calf
        elif bone == "chest" and z < 0.218:
            w = max(0, min(1, (z - 0.1) / 0.118))
            weights = {"chest": w, "spine": (1 - w) * 0.6, "pelvis": (1 - w) * 0.4}
        elif bone.startswith("foot.") and z > -0.46:
            w = min(1, (z + 0.46) / 0.061)
            weights = {bone: 1 - w, "shin." + bone[-1]: w}
        if weights:
            group(bone).remove([v.index])
            for name, w in weights.items():
                if w > 0:
                    group(name).add([v.index], w, "REPLACE")


def animate(rig, role):
    scene = bpy.context.scene
    scene.render.fps = 24
    duration, held, arm, elbow, inward, yaw, pitch = GESTURES[role]
    rig.animation_data_create()
    bones = rig.pose.bones

    def turn(name, x=0, y=0, z=0):
        drape.key(rig, name, frame, (x, y, z))

    # A single unit of time is one complete two-step stride.
    for clip, count in (("Trade", duration), ("Stride", 36 if role=="elder" else 28),
                        ("Run",24), ("Bow",48), ("Reach",48), ("Turn",48), ("Sit",60)):
        walk = clip in ("Stride","Run")
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        rig.animation_data.action = action
        for frame in range(0, count + 1, 2):
            t = 2 * pi * frame / count
            beat = sin(t)
            attention = (0.5 - 0.5 * cos(t)) ** 1.45
            lift = attention if clip=="Trade" else 0
            ease = .5-.5*cos(t)
            sit = ease if clip=="Sit" else 0
            bow = ease if clip=="Bow" else 0
            twist = beat if clip=="Turn" else 0
            # Distribute the bend above the broad waist to clear the vest.
            chest_bow = 14*bow if role == "trader" else 0
            sway = 0 if role == "elder" else (2.0 if walk else 1.3)
            turn(
                "spine",
                32*bow - chest_bow + (0 if role == "elder" else -0.9 + 1.1 * cos(t)),
                sway * beat * 0.34,
                sway * beat + 32*twist,
            )
            turn("chest", 0 if role == "elder" else chest_bow - 1.4 * lift, 0, -sway * 0.7 * beat)
            turn(
                "head",
                -pitch * lift + 1.7 * sin(2 * t),
                1.9 * beat,
                yaw * lift + 3 * sin(t - 0.4),
            )
            for side, sign in (("L", 1), ("R", -1)):
                tool = side == held
                cane = role == "elder" and side == "R"
                curl = tool and role not in ("physician", "elder")
                swing = sign * beat if walk else 0
                raise_arm = arm * lift if tool else 0
                reach = ease if clip=="Reach" and side=="L" else 0
                raise_arm += 85*reach
                bend = elbow * lift if tool else 0
                sweep = inward * lift if tool else 0
                if role == "embroiderer" and not tool:
                    raise_arm = 29 * lift
                    bend = (55 + 9 * sin(4 * t)) * lift
                    sweep = 46 * lift
                if role == "physician" and not tool:
                    bend = 45 * lift
                    sweep = 35 * lift
                turn(
                    "upper_arm." + side,
                    0 if cane else -4 - raise_arm + 9 * swing,
                    0 if cane else -sign * (4 + 3 * lift),
                    -sign * sweep * 0.36,
                )
                turn(
                    "forearm." + side,
                    0 if cane else -9 - bend - 2 * beat,
                    0,
                    -sign * sweep * 0.64,
                )
                turn(
                    "hand." + side,
                    0 if cane else (bend * 0.65 if tool else 5),
                    0,
                    sign * lift * 9 if tool else 0,
                )
                turn(
                    "fingers." + side, 0, sign * (65 if curl or cane else 13 + lift * 9)
                )
                stride = (7 if role == "elder" else 9) * swing
                flex = (
                    max(0, sign * cos(t)) ** 2 * (15 if role == "elder" else 23)
                    if walk
                    else 0
                )
                # Secondary motion follows the preceding phase of the parent.
                # The apron wraps over the knee instead of continuing straight.
                drape.swing(
                    rig, frame, t, sign, cuff="Sleeve."+side, skirt="Hem."+side,
                    walk=walk, lift=lift, reach=reach, bend=raise_arm+bend,
                    sit=sit, fall=14 if role == "butcher" else 1.3,
                )
                if clip=="Run":
                    stride += 19*swing
                    flex += 26*max(0,-swing)
                turn("thigh." + side, -stride - flex * .51 - 80*sit)
                flex += 80*sit
                turn("shin." + side, flex)
                turn("foot." + side, stride - (flex - 80*sit) * 0.49)
            if "Sash" in bones:
                angle,dy,dz = (-50,-.026,-.025) if role=="elder" else (-65,-.055,-.022)
                drape.compress(rig, "Sash", frame, sit, angle, (0, dy, dz))
            b = bones["pelvis"]
            offset = Vector(
                (0.009 * cos(t) if walk else 0, 0, -0.005 * beat * beat if walk else 0)
            )
            b.location = b.bone.matrix_local.to_quaternion().inverted() @ offset
            b.keyframe_insert("location", frame=frame, group="pelvis")
        for curve in action.fcurves:
            for key in curve.keyframe_points:
                key.interpolation = "LINEAR"
        rig.animation_data.action = None
    for b in bones:
        b.matrix_basis = Euler().to_matrix().to_4x4()
    scene.frame_start = 0
    scene.frame_end = duration
    scene.frame_set(0)
