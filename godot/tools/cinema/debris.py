"""The things that break in the bosses' entrances, made in Blender: each is cut into
pieces, the pieces are thrown, and the fall is saved with them as plain keys.

The fall is worked out here (fly) and not by Blender's own physics: pieces that start out
touching blow one another sky-high there, and it has no way to say how fast a piece leaves.

    pip install bpy        (Blender as a Python module; or run with blender -b -P)
    python tools/cinema/debris.py [name ...]     -> assets/cinema/<name>.glb
"""
import bpy, bmesh, math, os, random, sys
import numpy as np
from mathutils import Vector, Quaternion, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "cinema")
FPS = 30

def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS

def mat(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)

def link(name, bm, mats):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    for m in mats:
        me.materials.append(mat(m))
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o

def shatter(bm, seeds, gap=0.0):
    """Voronoi cells of a convex body: for each seed, cut away what is nearer another."""
    out = []
    for i, s in enumerate(seeds):
        c = bm.copy()
        for j, t in enumerate(seeds):
            if i == j or not c.verts:
                continue
            n = (t - s).normalized()
            mid = (s + t) * 0.5 - n * gap
            geom = c.verts[:] + c.edges[:] + c.faces[:]
            r = bmesh.ops.bisect_plane(c, geom=geom, plane_co=mid, plane_no=n, clear_outer=True, dist=1e-5)
            edges = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if edges:
                f = bmesh.ops.contextual_create(c, geom=edges)["faces"]
                for x in f:
                    x.material_index = 1          # the raw inside
        if len(c.verts) > 3:
            bmesh.ops.triangulate(c, faces=c.faces)
            bmesh.ops.recalc_face_normals(c, faces=c.faces)
            out.append(c)
    return out

def place(name, cells, mats):
    objs = []
    for i, c in enumerate(cells):
        mid = sum((v.co for v in c.verts), Vector()) / len(c.verts)
        bmesh.ops.translate(c, verts=c.verts, vec=-mid)
        o = link("%s_%02d" % (name, i), c, mats)
        o.location = mid
        objs.append(o)
    return objs

def throw(o, vel, spin, fric=0.7, bounce=0.12):
    """How a piece leaves: metres and turns (radians) a second."""
    THROWN[o] = (np.array(vel, float), np.array(spin, float), fric, bounce)

THROWN = {}

def fly(o, frames, sub=16):
    """One stiff piece under gravity over flat ground: where it is in every frame."""
    pts = np.array([v.co[:] for v in o.data.vertices])
    pts -= pts.mean(0)
    I = np.einsum("ij,ij->", pts, pts) * np.eye(3) - pts.T @ pts        # for a mass of 1
    Ii = np.linalg.inv(I / len(pts) + np.eye(3) * 1e-5)
    v, w, fric, bounce = THROWN[o]
    x, q, dt = np.array(o.location), Quaternion(), 1.0 / FPS / sub
    out = [(Vector(x), q.copy())]
    for f in range(frames - 1):
        for _ in range(sub):
            v = v + np.array((0, 0, -9.8 * dt))
            w = w * (1 - 0.25 * dt)
            x = x + v * dt
            if np.dot(w, w) > 1e-12:
                q = Quaternion(Vector(w), float(np.linalg.norm(w)) * dt) @ q
            R = np.array(q.to_matrix())
            arm = pts @ R.T
            z = arm[:, 2] + x[2]
            low = z.min()
            if low >= 0:
                continue
            J = R @ Ii @ R.T
            for i in np.argsort(z)[:5]:
                if z[i] >= 0.002:
                    break
                r = arm[i]
                u = v + np.cross(w, r)
                if u[2] >= 0:
                    continue
                up = np.array((0, 0, 1.0))
                k = 1 + np.cross(J @ np.cross(r, up), r)[2]
                jn = -(1 + (bounce if u[2] < -0.6 else 0)) * u[2] / k
                side = np.array((u[0], u[1], 0))
                s = np.linalg.norm(side)
                P = up * jn
                if s > 1e-5:
                    d = side / s
                    kt = 1 + np.dot(np.cross(J @ np.cross(r, d), r), d)
                    P = P - d * min(s / kt, fric * jn)
                v, w = v + P, w + J @ np.cross(r, P)
            x[2] -= low * 0.4                       # out of the ground, softly
            if np.dot(v, v) + 0.05 * np.dot(w, w) < 0.03:       # come to rest
                v, w = v * 0.8, w * 0.8
        out.append((Vector(x), q.copy()))
    return out

def bake(objs, frames, backwards=False, sink=0):
    """Writes every piece's flight down as keys."""
    sc = bpy.context.scene
    for o in objs:
        o.rotation_mode = "QUATERNION"
        row, last = fly(o, frames), None
        for i, (loc, q) in enumerate(row[::-1] if backwards else row):
            if last is not None and q.dot(last) < 0:
                q = -q
            last = q
            if sink and i > frames - sink:        # at the end they go down into the ground
                loc.z -= 0.5 * ((i - (frames - sink)) / sink) ** 2
            o.location, o.rotation_quaternion = loc, q
            o.keyframe_insert("location", frame=i + 1)
            o.keyframe_insert("rotation_quaternion", frame=i + 1)
    THROWN.clear()
    sc.frame_start, sc.frame_end = 1, frames

def save(name):
    os.makedirs(OUT, exist_ok=True)
    p = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", export_yup=True, export_animations=True,
        export_animation_mode="SCENE", export_anim_scene_split_object=False, export_force_sampling=True, export_frame_step=1,
        export_optimize_animation_size=True, export_texcoords=False, export_attributes=False,
        export_materials="EXPORT")
    print("SAVED", name, len(bpy.data.objects), "pieces", os.path.getsize(p) // 1024, "KB")

def lump(r, seed, squash=(1, 1, 1), rough=0.22, sub=3):
    """A rough convex rock."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    off = Vector((seed * 3.1, seed * 1.7, 0))
    for v in bm.verts:
        v.co *= 1.0 + rough * noise.noise(v.co * 1.3 / r + off)
        v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2]))
    h = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in h["geom_interior"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
    return bm

# ---------------------------------------------------------------- the pieces
def ice():
    """A pillar of ice with a man in it. It bursts outward from the middle."""
    random.seed(4)
    fresh()
    bm = bmesh.new()
    prof = [(0.98, 0), (0.86, 0.35), (0.78, 1.2), (0.70, 1.9), (0.42, 2.5), (0.10, 2.95)]
    rings = []
    for r, z in prof:
        rings.append([bm.verts.new(((r * (1 + 0.10 * math.sin(k * 2.4 + z))) * math.cos(k / 9 * math.tau),
            (r * (1 + 0.10 * math.cos(k * 1.9 + z))) * math.sin(k / 9 * math.tau), z)) for k in range(9)])
    for a, b in zip(rings, rings[1:]):
        for k in range(9):
            bm.faces.new((a[k], a[(k + 1) % 9], b[(k + 1) % 9], b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    h = bmesh.ops.convex_hull(bm, input=bm.verts)
    seeds = []
    while len(seeds) < 34:
        a, z = random.random() * math.tau, random.random() ** 0.9 * 2.8
        r = random.uniform(0.25, 0.8) * (1.0 if z < 2 else 0.5)
        seeds.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    objs = place("ice", shatter(bm, seeds), ["ice", "ice_in"])
    for o in objs:
        d = Vector((o.location.x, o.location.y, 0)).normalized()
        s = random.uniform(3.2, 6.8)
        throw(o, (d.x * s, d.y * s, random.uniform(1.0, 4.6)), [random.uniform(-9, 9) for _ in range(3)], 0.4, 0.25)
    bake(objs, 78, sink=18)
    save("ice")

def rock():
    """A boulder cloven down the middle: the two halves fall apart, chips fly."""
    random.seed(9)
    fresh()
    bm = lump(1.05, 2, (1.0, 0.9, 1.05))
    low = min(v.co.z for v in bm.verts)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, -low))
    seeds = [Vector((-0.42, 0, 0.95)), Vector((0.42, 0.02, 0.95))]
    for i in range(12):
        seeds.append(Vector((random.choice([-1, 1]) * random.uniform(0.03, 0.16), random.uniform(-0.75, 0.75), random.uniform(1.0, 2.05))))
    cells = shatter(bm, seeds)
    objs = place("rock", cells, ["rock", "rock_in"])
    for o in objs:
        side = 1 if o.location.x > 0 else -1
        if o.dimensions.z > 1.1:
            throw(o, (side * 1.7, 0, 0.5), (0, side * 1.25, 0))
        else:
            throw(o, (side * random.uniform(0.8, 3.4), random.uniform(-3.2, 1.4), random.uniform(2.4, 6.0)), [random.uniform(-10, 10) for _ in range(3)])
    bake(objs, 78)
    save("rock")

def slab():
    """The paved ground under a great blow: it breaks and is thrown up in a ring."""
    random.seed(12)
    fresh()
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=22, radius1=2.3, radius2=2.2, depth=0.26)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, 0.14))
    seeds = [Vector((random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), 0.14))]
    for ring, n in ((0.8, 7), (1.45, 12), (2.05, 16)):
        for k in range(n):
            a = (k + random.uniform(-0.3, 0.3)) / n * math.tau
            r = ring + random.uniform(-0.14, 0.14)
            seeds.append(Vector((r * math.cos(a), r * math.sin(a), 0.14 + random.uniform(-0.04, 0.04))))
    objs = place("slab", shatter(bm, seeds), ["rock", "rock_in"])
    for o in objs:
        r = math.hypot(o.location.x, o.location.y)
        d = Vector((o.location.x, o.location.y, 0)).normalized() if r > 0.1 else Vector((0, 1, 0))
        up = max(0.8, 6.2 - 1.9 * r) * random.uniform(0.6, 1.15)
        throw(o, (d.x * (0.8 + r * 0.7), d.y * (0.8 + r * 0.7), up), (-d.y * random.uniform(2, 7), d.x * random.uniform(2, 7), random.uniform(-2, 2)))
    bake(objs, 72, sink=16)
    save("slab")

def jar():
    """A wine jar thrown down."""
    random.seed(3)
    fresh()
    bm = bmesh.new()
    prof = [(0.13, 0.0), (0.24, 0.12), (0.27, 0.26), (0.20, 0.42), (0.10, 0.50)]
    for r, z in prof:
        for k in range(14):
            bm.verts.new((r * math.cos(k / 14 * math.tau), r * math.sin(k / 14 * math.tau), z))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    seeds = [Vector((random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), random.uniform(0.03, 0.46))) for _ in range(18)]
    objs = place("jar", shatter(bm, seeds), ["jar", "jar_in"])
    for o in objs:
        d = Vector((o.location.x, o.location.y, 0)).normalized()
        s = random.uniform(1.4, 3.4)
        throw(o, (d.x * s, d.y * s, random.uniform(0.8, 3.0)), [random.uniform(-14, 14) for _ in range(3)], 0.5, 0.3)
    bake(objs, 60, sink=10)
    save("jar")

def stele():
    """The broken stele of 断碑谷. It falls to pieces here and the game sees that backwards:
    the pieces rise off the ground and stand together again."""
    random.seed(21)
    fresh()
    bm = bmesh.new()
    w, d, h = 1.5, 0.34, 3.6
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h * 0.86), (w * 0.34, h), (-w * 0.34, h), (-w / 2, h * 0.86)]
    for y in (-d / 2, d / 2):
        for x, z in pts:
            bm.verts.new((x, y, z))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    seeds = [Vector((random.uniform(-w / 2, w / 2), random.uniform(-d / 3, d / 3), random.uniform(0.1, h))) for _ in range(26)]
    objs = place("stele", shatter(bm, seeds), ["rock", "glow"])
    for o in objs:
        z = o.location.z
        throw(o, (random.uniform(-1.6, 1.6) + o.location.x * 1.5, random.uniform(-2.2, 2.2), random.uniform(-0.5, 2.0) + z * 0.35), [random.uniform(-5, 5) for _ in range(3)])
    bake(objs, 75, backwards=True)
    save("stele")

ALL = {"ice": ice, "rock": rock, "slab": slab, "jar": jar, "stele": stele}
if __name__ == "__main__":
    for n in [a for a in sys.argv[1:] if a in ALL] or ALL:
        ALL[n]()
