"""An animator's rig over the game's skeleton, run inside Blender.

A performance is a bed of the game's own clips with controls laid over it: hips, chest, head,
hands and feet, each keyed as [time, weight, ...] in the figure's own space (metres; +Z ahead,
+X its left, +Y up; angles in degrees: yaw to its left, pitch down, roll to its right).
At weight 0 a control leaves the clip alone. Arms and legs are solved from hands and feet.
"""
import bpy, json, math, os, struct
from bisect import bisect_right
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
CHARS = os.path.join(HERE, "..", "..", "assets", "chars")
FPS = 30
UP = Vector((0, 1, 0))
TO_GAME = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))      # Blender's Z-up to the game's Y-up
FINGERS = ("thumb", "index", "middle", "ring", "pinky")

class Rig:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.clips, self.len = {}, {}
        arm = None
        for f in ("mann", "ual2_set"):
            known = set(bpy.data.actions)
            have = set(bpy.data.objects)
            bpy.context.scene.render.fps = FPS
            bpy.ops.import_scene.gltf(filepath=os.path.join(CHARS, f + ".glb"))
            if arm is None:
                arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
            for a in bpy.data.actions:
                if a not in known:
                    self._read(a)
        self.names, self.parent, self.rest, self.rest_g = [], {}, {}, {}
        for b in arm.data.bones:
            self.names.append(b.name)
            self.parent[b.name] = b.parent.name if b.parent else None
            m = b.matrix_local if b.parent is None else b.parent.matrix_local.inverted() @ b.matrix_local
            self.rest[b.name] = (m.to_translation(), m.to_quaternion())
            g = b.matrix_local
            self.rest_g[b.name] = (TO_GAME @ g.to_translation(), (TO_GAME @ g.to_3x3()).to_quaternion())
        self.speed = {}

    def _read(self, act):
        ch = {}
        for bag in act.layers[0].strips[0].channelbags:
            for c in bag.fcurves:
                if 'pose.bones["' not in c.data_path:
                    continue
                bone, prop = c.data_path.split('"')[1], c.data_path.rsplit(".", 1)[1]
                if prop in ("rotation_quaternion", "location"):
                    ch.setdefault((bone, prop), {})[c.array_index] = c
        name = act.name[:-5] if act.name.endswith("_Loop") else act.name
        n = int(round(act.frame_range[1]))
        rows = []
        for f in range(n + 1):
            row = {}
            for (bone, prop), cs in ch.items():
                row[(bone, prop)] = tuple(cs[i].evaluate(f) if i in cs else (1.0 if prop[0] == "r" and i == 0 else 0.0) for i in range(4 if prop[0] == "r" else 3))
            rows.append(row)
        self.clips[name], self.len[name] = rows, n / FPS

    def sample(self, clip, t, loop):
        rows = self.clips[clip]
        f = t * FPS
        n = len(rows) - 1
        f = f % n if loop else min(max(f, 0), n)
        i = min(int(f), n - 1)
        k = f - i
        a, b, out = rows[i], rows[i + 1], {}
        for key, va in a.items():
            vb = b[key]
            if key[1][0] == "r":
                out[key] = Quaternion(va).slerp(Quaternion(vb), k) if Quaternion(va).dot(Quaternion(vb)) >= 0 else Quaternion(va).slerp(-Quaternion(vb), k)
            else:
                out[key] = Vector(va).lerp(Vector(vb), k)
        return out

    def local(self, s):
        """Clip values to rotations against the parent; and where the hips are."""
        q = {}
        for n in self.names:
            r = self.rest[n][1]
            b = s.get((n, "rotation_quaternion"))
            q[n] = r @ b if b is not None else r.copy()
        loc = s.get(("pelvis", "location"), Vector())
        return q, self.rest["pelvis"][0] + self.rest["pelvis"][1] @ loc

    def fk(self, q, hip):
        g = {}
        for n in self.names:
            p = self.parent[n]
            if p is None:
                g[n] = (Vector(), TO_GAME.to_quaternion() @ q[n])
            else:
                pos = hip if n == "pelvis" else self.rest[n][0]
                g[n] = (g[p][0] + g[p][1] @ pos, g[p][1] @ q[n])
        return g

    def pace(self, clip):
        """How fast a walk goes over the ground: the foot that is down moves back at this speed."""
        if clip not in self.speed:
            v = []
            last = None
            for i in range(41):
                g = self.fk(*self.local(self.sample(clip, i / 40 * self.len[clip], False)))
                l, r = g["foot_l"][0], g["foot_r"][0]
                if last:
                    k = 0 if l.y < r.y else 1
                    v.append((last[k].z - (l, r)[k].z) / (self.len[clip] / 40))
                last = (l.copy(), r.copy())
            v.sort()
            self.speed[clip] = sum(v[10:30]) / 20
        return self.speed[clip]

def euler(y, p, r):
    return Quaternion(UP, math.radians(y)) @ Quaternion((1, 0, 0), math.radians(p)) @ Quaternion((0, 0, 1), math.radians(r))

def hermite(keys, t):
    """A smooth line through the keys that never swings past one (Fritsch-Carlson)."""
    ts = [k[0] for k in keys]
    if t <= ts[0]:
        return list(keys[0][1:])
    if t >= ts[-1]:
        return list(keys[-1][1:])
    i = bisect_right(ts, t) - 1
    h = ts[i + 1] - ts[i]
    x = (t - ts[i]) / h
    out = []
    for c in range(1, len(keys[0])):
        def slope(j):
            return (keys[j + 1][c] - keys[j][c]) / (ts[j + 1] - ts[j])
        def tan(j):
            if j == 0 or j == len(keys) - 1:
                return 0.0
            a, b = slope(j - 1), slope(j)
            if a * b <= 0:
                return 0.0
            return 2 * a * b / (a + b)
        a, b = keys[i][c], keys[i + 1][c]
        out.append((2 * x ** 3 - 3 * x * x + 1) * a + (x ** 3 - 2 * x * x + x) * h * tan(i) + (3 * x * x - 2 * x ** 3) * b + (x ** 3 - x * x) * h * tan(i + 1))
    return out

def turn(frm, to):
    return frm.rotation_difference(to)

FINGERS = ("thumb", "index", "middle", "ring", "pinky")

class Act:
    """One performance: what is keyed, and how a frame of it is solved."""
    def __init__(self, rig, sec):
        self.rig, self.sec = rig, sec
        self.bed = []            # [t, clip, start in the clip, speed, blend, loop]
        self.keys = {}
        self.fist = (0.0, 0.0)   # left, right: closed whatever the clip does
        self.fist_from = None

    def clip(self, t, name, at=0.0, speed=1.0, blend=0.3, loop=None):
        self.bed.append([t, name, at, speed, blend, loop if loop is not None else name in ("Idle", "Walk", "Walk_Formal", "Sword_Idle", "Jog_Fwd", "Sprint", "Idle_FoldArms", "Idle_Talking", "Jump")])
        return self

    def key(self, ch, *rows):
        self.keys.setdefault(ch, []).extend([list(map(float, r)) for r in rows])
        self.keys[ch].sort(key=lambda r: r[0])
        return self

    def walk(self, t0, t1, frm, to, clip="Walk_Formal"):
        """Walk along Z between two marks in this time, the feet keeping step with the ground."""
        d = abs(to - frm)
        self.clip(t0, clip, 0.0, d / (t1 - t0) / self.rig.pace(clip), 0.25, True)
        return self

    def val(self, ch, t):
        k = self.keys.get(ch)
        return hermite(k, t) if k else None

    def solve(self, t):
        R = self.rig
        # the bed of clips
        q, hip = None, None
        for (t0, clip, at, sp, blend, loop) in self.bed:
            if t < t0 and q is not None:
                break
            q2, h2 = R.local(R.sample(clip, at + (t - t0) * sp, loop))
            k = 1.0 if q is None else min(1.0, (t - t0) / max(blend, 1e-4))
            k = k * k * (3 - 2 * k)
            if k >= 1.0:
                q, hip = q2, h2
            else:
                q = {n: (q[n].slerp(q2[n], k) if q[n].dot(q2[n]) >= 0 else q[n].slerp(-q2[n], k)) for n in q}
                hip = hip.lerp(h2, k)
        g = R.fk(q, hip)
        feet = {s: (g["foot_" + s][0].copy(), g["foot_" + s][1].copy()) for s in "lr"}
        rest = R.rest_g
        body = g["root"][1]

        def aim(n, rot):
            """Turn a bone to this rotation in the figure's space, and what hangs from it."""
            nonlocal g
            p = R.parent[n]
            q[n] = g[p][1].inverted() @ rot
            g = R.fk(q, hip)

        v = self.val("hip", t)                     # w, x, y, z, yaw, pitch, roll
        if v:
            at = g["pelvis"][0].lerp(Vector(v[1:4]), v[0])
            hip = R.rest["root"][1].inverted() @ (TO_GAME.to_quaternion().inverted() @ at)
            rot = g["pelvis"][1].slerp(euler(*v[4:7]) @ rest["pelvis"][1], v[0])
            aim("pelvis", rot)
        v = self.val("chest", t)                   # w, yaw, pitch, roll
        if v:
            want = euler(*v[1:4]) @ rest["spine_03"][1]
            for n, k in (("spine_01", 0.34), ("spine_02", 0.5), ("spine_03", 1.0)):
                d = want @ g["spine_03"][1].inverted()
                if d.w < 0:
                    d = -d
                aim(n, Quaternion().slerp(d, k * v[0]) @ g[n][1])
        v = self.val("head", t)
        if v:
            want = euler(*v[1:4]) @ rest["Head"][1]
            for n, k in (("neck_01", 0.45), ("Head", 1.0)):
                d = want @ g["Head"][1].inverted()
                if d.w < 0:
                    d = -d
                aim(n, Quaternion().slerp(d, k * v[0]) @ g[n][1])
        for s, sx in (("l", 1), ("r", -1)):
            self._leg(s, sx, t, feet[s], g, q, aim, lambda: g)
        for s, sx in (("r", -1), ("l", 1)):        # the right first: the left may take hold of its weapon
            self._arm(s, sx, t, q, aim, lambda: g)
        for i, s in enumerate("lr"):
            shut = self.fist[i]
            if i == 1 and self.fist_from is not None:        # empty-handed until then
                shut = min(1.0, max(0.0, (t - self.fist_from) / 0.1))
            if i == 0:
                shut = max(shut, (self.val("grip", t) or [0])[0])
            flat = (self.val("palm_" + s, t) or [0])[0]
            if flat > 0:                                     # the open hand: fingers straight, as in the rest pose
                for n in q:
                    if n.endswith("_" + s) and n.split("_")[0] in FINGERS:
                        q[n] = q[n].slerp(self.rig.rest[n][1], flat * 0.92)
                shut *= 1 - flat
            if shut > 0:
                for n in R.names:
                    if n.endswith("_" + s) and n.split("_")[0] in FINGERS:
                        q[n] = q[n].slerp(self.rig.closed[n], shut)
        return q, hip

    def _limb(self, names, goal, rot, pole, aim, get):
        a, b, c = names
        g = get()
        A, B, C = g[a][0], g[b][0], g[c][0]
        la, lb = (B - A).length, (C - B).length
        d = goal - A
        L = min(max(d.length, abs(la - lb) + 0.01), (la + lb) * 0.999)
        d = d.normalized()
        along = (la * la + L * L - lb * lb) / (2 * L)
        side = (pole - d * pole.dot(d))
        side = side.normalized() if side.length > 1e-4 else Vector((0, 0, 1))
        elbow = A + d * along + side * math.sqrt(max(0.0, la * la - along * along))
        aim(a, turn(B - A, elbow - A) @ g[a][1])
        g = get()
        aim(b, turn(g[c][0] - g[b][0], (A + d * L) - g[b][0]) @ g[b][1])
        if rot is not None:
            aim(c, rot)

    def _leg(self, s, sx, t, base, g0, q, aim, get):
        v = self.val("foot_" + s, t)               # w, x, y (of the sole), z, yaw, pitch (heel up), knee out
        names = ("thigh_" + s, "calf_" + s, "foot_" + s)
        if v is None and "hip" not in self.keys:
            return
        g = get()
        pos, rot = base
        pole = euler(0, 0, 0) @ Vector((0.12 * sx, 0, 1))
        if v:
            r = euler(v[4], v[5], 0)
            want = Vector(v[1:4]) + Vector((0, 0.104, 0)) + (r @ Vector((0, 0, -0.10)) - Vector((0, 0, -0.10)))
            pos = pos.lerp(want, v[0])
            rot = rot.slerp(r @ self.rig.rest_g["foot_" + s][1], v[0])
            out = euler(v[4], 0, 0) @ Vector((0, 0, 1)) + Vector((sx, 0, 0)) * v[6]
            pole = pole.lerp(out, v[0])
        else:
            # keep the knee the clip gave
            k = g["calf_" + s][0] - (g["thigh_" + s][0] + g["foot_" + s][0]) * 0.5
            pole = k + Vector((0, 0, 0.05))
        self._limb(names, pos, rot, pole, aim, get)

    def _arm(self, s, sx, t, q, aim, get):
        v = self.val("hand_" + s, t)               # w, x, y, z (the grip), weapon dir x3, knuckles x3, elbow out, elbow up
        grip = self.val("grip", t) if s == "l" else None
        if v is None and grip is None:
            return
        g = get()
        n = "hand_" + s
        w = 0.0
        pos, rot = g[n][0].copy(), g[n][1].copy()
        shoulder = g["upperarm_" + s][0]
        mid = g["lowerarm_" + s][0] - (shoulder + pos) * 0.5
        pole = mid.normalized() if mid.length > 0.02 else Vector((0.4 * sx, -1, -0.3))
        palm = Vector((0.033 * sx, 0.084, 0.004))
        def frame(z, y):
            z = Vector(z).normalized()
            y = Vector(y) - z * Vector(y).dot(z)
            y = y.normalized() if y.length > 1e-3 else z.orthogonal().normalized()
            return Matrix((y.cross(z), y, z)).transposed().to_quaternion()
        if v and v[0] > 0.001:
            w = v[0]
            r = frame(v[4:7], v[7:10])
            p = Vector(v[1:4]) - r @ palm
            pos, rot = pos.lerp(p, w), rot.slerp(r, w)
            pole = pole.lerp(Vector((sx * v[10], v[11], -0.35)).normalized(), w)
        if grip and grip[0] > 0.001:               # the left hand on the shaft, this far along it
            gr = get()["hand_r"]
            start = gr[0] + gr[1] @ Vector((-0.033, 0.084, 0.004))
            axis = gr[1] @ Vector((0, 0, 1))
            at = start + axis * grip[1]
            y = at - shoulder
            z = -axis if grip[1] > 0 else axis
            r = frame(z, y)
            pos, rot = pos.lerp(at - r @ palm, grip[0]), rot.slerp(r, grip[0])
            pole = pole.lerp(Vector((sx * 0.6, -1, -0.3)).normalized(), grip[0])
            w = max(w, grip[0])
        if w <= 0.001:
            return
        # the shoulder goes with a hand held high or across
        d = (pos - shoulder)
        lift = max(0.0, d.normalized().dot(UP)) * 24 * w
        c = "clavicle_" + s
        aim(c, Quaternion((0, 0, 1), math.radians(lift * sx)) @ g[c][1])
        self._limb(("upperarm_" + s, "lowerarm_" + s, n), pos, rot, pole, aim, get)
        # half of the wrist's twist is taken by the forearm
        rl = self.rig.rest[n][1].inverted() @ q[n]
        tw = Quaternion((rl.w, 0, rl.y, 0))
        if tw.magnitude > 1e-4:
            tw.normalize()
            if tw.w < 0:
                tw = -tw
            half = Quaternion().slerp(tw, 0.5)
            hand = get()[n][1].copy()
            fore = get()["lowerarm_" + s][1].copy()
            aim("lowerarm_" + s, fore @ (self.rig.rest[n][1] @ half @ self.rig.rest[n][1].inverted()))
            aim(n, hand)

def thin(ts, vals, tol, quat):
    """Drops the keys a straight line between their neighbours gives anyway."""
    keep = [0, len(ts) - 1]
    stack = [(0, len(ts) - 1)]
    while stack:
        a, b = stack.pop()
        worst, wi = 0.0, -1
        for i in range(a + 1, b):
            k = (ts[i] - ts[a]) / (ts[b] - ts[a])
            if quat:
                e = 1.0 - abs(Quaternion(vals[a]).slerp(Quaternion(vals[b]), k).dot(Quaternion(vals[i])))
                e = math.acos(max(-1.0, min(1.0, 1.0 - e))) * 2
            else:
                e = (Vector(vals[a]).lerp(Vector(vals[b]), k) - Vector(vals[i])).length
            if e > worst:
                worst, wi = e, i
        if worst > tol:
            keep.append(wi)
            stack += [(a, wi), (wi, b)]
    return sorted(keep)

def write(rig, acts, path):
    """The performances as one GLB on the game's skeleton: turns of the bones, nothing else."""
    raw = open(os.path.join(CHARS, "mann.glb"), "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = bytearray(raw[20 + n + 8:])
    node = {x.get("name"): i for i, x in enumerate(j["nodes"])}
    # keep the skin (it makes the skeleton) and a scrap of mesh to hang it on
    used = [j["skins"][0]["inverseBindMatrices"]]
    out, acc, views = bytearray(), [], []
    def add(data, ctype, kind, count, lo=None, hi=None):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data)})
        out.extend(data)
        a = {"bufferView": len(views) - 1, "componentType": ctype, "count": count, "type": kind}
        if lo is not None:
            a["min"], a["max"] = lo, hi
        acc.append(a)
        return len(acc) - 1
    a = j["accessors"][used[0]]
    v = j["bufferViews"][a["bufferView"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    j["skins"][0]["inverseBindMatrices"] = add(bytes(blob[o:o + 64 * a["count"]]), 5126, "MAT4", a["count"])
    tri = add(struct.pack("<9f", *([0.0] * 9)), 5126, "VEC3", 3, [0, 0, 0], [0, 0, 0])
    jo = add(struct.pack("<12B", *([0] * 12)), 5121, "VEC4", 3)
    we = add(struct.pack("<12f", *([1.0, 0, 0, 0] * 3)), 5126, "VEC4", 3)
    j["meshes"] = [{"name": "Mannequin", "primitives": [{"attributes": {"POSITION": tri, "JOINTS_0": jo, "WEIGHTS_0": we}}]}]
    j.pop("materials", None)
    j["animations"] = []
    for name, act in acts.items():
        N = int(round(act.sec * FPS))
        ts = [i / FPS for i in range(N + 1)]
        rows, hips = {b: [] for b in rig.names}, []
        for t in ts:
            q, hip = act.solve(t)
            hips.append(tuple(hip))
            for b in rig.names:
                e = q[b]
                if rows[b] and e.dot(Quaternion(rows[b][-1])) < 0:
                    e = -e
                rows[b].append(tuple(e))
        an = {"name": name, "channels": [], "samplers": []}
        def channel(b, path, vals, tol, quat):
            k = thin(ts, vals, tol, quat)
            if len(k) == 2 and max(abs(x - y) for x, y in zip(vals[0], vals[-1])) < 1e-4:
                k = [0]
            tt = [ts[i] for i in k]
            ti = add(struct.pack("<%df" % len(tt), *tt), 5126, "SCALAR", len(tt), [tt[0]], [tt[-1]])
            if quat:
                vi = add(b"".join(struct.pack("<4f", vals[i][1], vals[i][2], vals[i][3], vals[i][0]) for i in k), 5126, "VEC4", len(k))
            else:
                vi = add(b"".join(struct.pack("<3f", *vals[i]) for i in k), 5126, "VEC3", len(k))
            an["samplers"].append({"input": ti, "output": vi, "interpolation": "LINEAR"})
            an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": node[b], "path": path}})
        channel("pelvis", "translation", hips, 0.002, False)
        for b in rig.names:
            if "leaf" in b or b == "root":
                continue
            channel(b, "rotation", rows[b], 0.03 if b.split("_")[0] in FINGERS else 0.007, True)
        j["animations"].append(an)
    j["accessors"], j["bufferViews"] = acc, views
    while len(out) % 4:
        out.append(0)
    j["buffers"] = [{"byteLength": len(out)}]
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    return os.path.getsize(path)
