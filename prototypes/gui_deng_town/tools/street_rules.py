"""Check street parcels before generating the runtime plan. Dimensions in metres."""
import math
import re

# min frontage, max frontage, min depth, max depth
LIMITS = {
    "小户": (4, 5.5, 4.5, 6.5),
    "普通": (5, 8, 6, 10),
    "店宅": (6, 10, 6, 10),
    "大宅": (6, 10, 7, 11),
}
# Retained constraints, not a general waiver for new lots.
LEGACY = {
    2: ("普通", 5.03, 5.95, "更楼夹在老槐树冠与河岸之间"),
    3: ("店宅", 3.74, 3.1, "封门铺幻境入口与固定调查点"),
    4: ("店宅", 5.25, 5.2, "染坊前铺后宅与东岸过巷"),
    6: ("店宅", 4.6, 4.5, "客栈后巷的小纸扎铺面"),
    13: ("普通", 4.95, 6.5, "入镇街转弯与老槐树冠"),
    18: ("普通", 6.2, 4.95, "井巷与北市夹角，左右分间"),
    43: ("小户", 3.74, 3.1, "旧街引路灯单间样板"),
}
HAND_BUILT = {1, 30}


def corners_of(b, eave=.36):
    angle = math.radians(b["yaw"])
    c, s = math.cos(angle), math.sin(angle)
    x, z = b["front"]
    return [(x + u*c + v*s, z - u*s + v*c)
            for u in (-b["width"]/2-eave, b["width"]/2+eave)
            for v in (-eave, b["depth"]+eave)]


def separated(a, b):
    # Separating axes of the two oriented roof rectangles.
    for box in (a, b):
        for x, z in box[1:3]:
            dx, dz = x-box[0][0], z-box[0][1]
            p, q = ([dx*i + dz*j for i, j in shape] for shape in (a, b))
            if max(min(q)-max(p), min(p)-max(q)) >= .05*math.hypot(dx, dz):
                return True
    return False


def validate(data, root):
    source = (root/"scenes/interiors/residents.gd").read_text(encoding="utf8")
    records = source.split("const LOTS={")[1].split("\n}")[0]
    expected = {int(k) for k in re.findall(r"^\s*(\d+)\s*:", records, re.M)} | HAND_BUILT | {3}
    parcels = data["buildings"]
    ids = [b["id"] for b in parcels]
    if any(type(i) is not int or i<=0 for i in ids):
        raise ValueError("门牌必须是正整数")
    if len(ids) != len(set(ids)) or set(ids) != expected:
        raise ValueError(f"门牌重复或与住户记录不符 {set(ids) ^ expected}")
    roofs = {}
    for b in parcels:
        lot = b["id"]
        if lot in HAND_BUILT:
            if "front" in b or "outline" not in b:
                raise ValueError(f"{lot} 号由手工场景维护")
            continue
        w, d, floors = b["width"], b["depth"], b["floors"]
        if len(b["front"]) != 2 or not all(math.isfinite(v) for v in [*b["front"], b["yaw"], b.get("min_base",0), w, d]):
            raise ValueError(f"{lot} 号坐标无效")
        low, high, short, long = LIMITS[b["use"]]
        if lot in LEGACY:
            use, low, short, reason = LEGACY[lot]
            if b["use"] != use or b.get("constraint") != reason:
                raise ValueError(f"{lot} 号需核对存量限制")
        if not (low <= w <= high and short <= d <= long):
            raise ValueError(f"{lot} 号尺寸越界 {w} × {d}")
        if type(floors) is not int or floors not in (1, 2) or (floors == 2 and (d < 5.95 or w < 4.95)):
            raise ValueError(f"{lot} 号楼层或楼梯空间无效")
        box = corners_of(b)
        for other, existing in roofs.items():
            if not separated(existing, box):
                raise ValueError(f"{lot} 与 {other} 号檐距小于 0.05 米")
        roofs[lot] = box
    # The open proscenium shares a threshold and lot with the dressing room.
    home = next(b for b in parcels if b["id"] == 15)
    if home["yaw"] != 180 or home["floors"] != 1:
        raise ValueError("旧戏台后台须单层朝南")
    x, z = home["front"]
    stage = dict(front=[x, z], yaw=0, width=6.92, depth=5.3)
    canopy = corners_of(dict(stage, front=[x, z-.275], width=7.95, depth=6.35), 0)
    for lot, box in roofs.items():
        if lot != 15 and not separated(canopy, box):
            raise ValueError(f"{lot} 号与戏台前檐冲突")
    # NPC routes use matching vertices. Crossing segments alone do not form a junction.
    routes = {}
    segments = []
    for name, width, points in data["roads"]:
        if name in routes:
            raise ValueError(f"街道重复 {name}")
        if not math.isfinite(width) or not all(len(pt)==2 and all(map(math.isfinite,pt)) for pt in points):
            raise ValueError(f"{name} 路径坐标错误")
        if width < 2.15 or len(points) < 2 or any(math.dist(a,b) < .1 for a,b in zip(points,points[1:])):
            raise ValueError(f"{name} 路宽不足或有无效路段")
        # A direct lane and its slightly bent copy can have different vertex counts.
        for a, end in zip(points, points[1:]):
            for other, p, q in segments:
                if name == other:
                    continue
                # Shared approaches can meet at a junction. Reject long runs
                # that stay within half a metre along the same road axis.
                if overlaps(a, end, p, q) or overlaps(p, q, a, end):
                    raise ValueError(f"道路重叠 {name} / {other}")
            segments.append((name, a, end))
        routes[name] = set(map(tuple, points))
        for a, end in zip(points, points[1:]):
            if lane_gap(stage, a, end) < width*.5:
                raise ValueError(f"{name} 侵入戏台台基")
        for b in parcels:
            if b["id"] in HAND_BUILT:
                continue
            for a, end in zip(points, points[1:]):
                if lane_gap(b, a, end) < .45:
                    raise ValueError(f"{name} 中线过于靠近 {b['id']} 号外墙")

    connected = routes.pop("入镇街", set())
    if not connected:
        raise ValueError("缺少入镇街")
    while routes:
        for name in list(routes):
            if connected.intersection(routes[name]):
                connected.update(routes.pop(name))
                break
        else:
            raise ValueError(f"道路未接入主镇 {list(routes)}")


def lane_gap(b, a, end):
    # Distance along the separating axis between a wall box and a lane centreline.
    angle = math.radians(b["yaw"])
    c, s = math.cos(angle), math.sin(angle)
    corners = corners_of(b, 0)
    dx, dz = end[0]-a[0], end[1]-a[1]
    result = 0
    for ux, uz in [(c, -s), (s, c), (-dz, dx)]:
        p, q = ([i*ux + j*uz for i, j in shape] for shape in (corners, (a, end)))
        result = max(result, (min(p)-max(q))/math.hypot(ux, uz), (min(q)-max(p))/math.hypot(ux, uz))
    return result


def overlaps(a, b, p, q):
    length = math.dist(a, b)
    dx, dz = (b[0]-a[0])/length, (b[1]-a[1])/length
    def project(point):
        x, z = point[0]-a[0], point[1]-a[1]
        return x*dx+z*dz, x*dz-z*dx

    (lo, u), (hi, v) = sorted((project(p), project(q)))
    start, end = max(0, lo), min(length, hi)
    if end-start < 3:
        return False
    return all(abs(u+(v-u)*(t-lo)/(hi-lo)) < .5 for t in (start, end))
