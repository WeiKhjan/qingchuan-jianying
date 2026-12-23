"""The porcelain mask of 无面堂: a sculpted shell and what is painted on it.

    python tools/cinema/mask.py   -> assets/cinema/mask.glb, assets/cinema/mask.png

The picture holds coverage, not colours, so one mask serves every master:
red = ink (brows, mouth, eye rims), green = the second colour (tears, brow mark), blue = the eye holes.
"""
import bpy, math, os, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "cinema")
W, T, B = 0.094, 0.135, -0.112          # half width, top, bottom (metres, from the middle of the face)

def ss(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)

def half(y):
    """Half width of the face at a height."""
    v = (y - B) / (T - B)
    return W * np.clip(np.sin(np.pi * np.clip(0.13 + 0.70 * v ** 0.8, 0, 1)), 0, 1) ** 0.62

def bump(x, y, cx, cy, rx, ry):
    return np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)

def eye(ax, y):
    """The slit: below 0 inside. It climbs outward, narrow and long."""
    u = (ax - 0.040) / 0.027
    mid = 0.018 + 0.010 * u + 0.003 * u * u
    return np.abs(y - mid) - 0.0085 * np.sqrt(np.clip(1 - u * u, 0, 1)) + np.where(np.abs(u) > 1, (np.abs(u) - 1) * 0.027, 0)

def depth(x, y):
    a = np.abs(x)
    z = 0.118 * np.sqrt(np.clip(1 - (x / 0.112) ** 2, 0.02, 1)) - 0.9 * np.clip(y - 0.04, 0, 1) ** 2 * 3.0 - 1.6 * np.clip(-0.05 - y, 0, 1) ** 2
    z += 0.020 * bump(x, y, 0, -0.012, 0.013, 0.036) + 0.010 * bump(x, y, 0, -0.028, 0.019, 0.012)      # nose
    z += 0.012 * bump(a, y, 0.034, 0.040 , 0.030, 0.011) + 0.006 * bump(a, y, 0.062, 0.052, 0.018, 0.012)  # brows, rising
    z += 0.009 * bump(a, y, 0.056, -0.022, 0.020, 0.018)                                                 # cheekbones
    z -= 0.011 * bump(a, y, 0.040, 0.016, 0.024, 0.013)                                                  # sockets
    z -= 0.007 * bump(a, y, 0.050, -0.062, 0.018, 0.022)                                                 # hollow cheeks
    z += 0.007 * bump(x, y, 0, -0.063, 0.030, 0.007) + 0.008 * bump(x, y, 0, -0.096, 0.020, 0.012)       # lips, chin
    return z

def shell():
    n, m = 25, 31
    vs, uv, fs = [], [], []
    for j in range(m):
        y = B + (T - B) * j / (m - 1)
        for i in range(n):
            u = -1 + 2 * i / (n - 1)
            x = float(half(y)) * math.copysign(abs(u) ** 0.92, u)
            vs.append((x, -float(depth(np.float64(x), np.float64(y))), y))       # Blender: the face looks to -Y
            uv.append((0.5 + x / 0.2, (y - B) / (T - B)))
    for j in range(m - 1):
        for i in range(n - 1):
            a = j * n + i
            fs.append((a, a + 1, a + n + 1, a + n))
    me = bpy.data.meshes.new("Mask")
    me.from_pydata(vs, [], fs)
    lay = me.uv_layers.new()
    for l in me.loops:
        lay.data[l.index].uv = uv[l.vertex_index]
    o = bpy.data.objects.new("Mask", me)
    bpy.context.collection.objects.link(o)
    sol = o.modifiers.new("rim", "SOLIDIFY")
    sol.thickness, sol.offset = 0.006, -1.0
    return o

def horns():
    vs, fs = [], []
    k = 7
    for side in (-1, 1):
        base = len(vs)
        for j in range(8):
            t = j / 7
            c = (side * (0.046 + 0.034 * math.sin(t * 1.7)), -0.098 - 0.030 * math.sin(t * 2.4) + 0.03 * t, 0.088 + 0.115 * t)
            r = 0.0145 * (1 - t) ** 0.75 + 0.0006
            for i in range(k):
                a = i / k * math.tau
                vs.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + 0.4 * r * math.sin(a)))
        for j in range(7):
            for i in range(k):
                a, b = base + j * k + i, base + j * k + (i + 1) % k
                fs.append((a, b, b + k, a + k))
    me = bpy.data.meshes.new("Horns")
    me.from_pydata(vs, [], fs)
    o = bpy.data.objects.new("Horns", me)
    bpy.context.collection.objects.link(o)
    return o

def paint(n=256):
    g = (np.arange(n) + 0.5) / n
    X, V = np.meshgrid((g - 0.5) * 0.2, g[::-1])
    Y = B + V * (T - B)
    a, px = np.abs(X), 0.0011
    on = lambda d: np.clip(0.5 - d / px, 0, 1)
    e = eye(a, Y)
    hole = on(e)
    ink = on(np.abs(e - 0.0016) - 0.0016)                                             # the rim of the eyes
    u = (a - 0.012) / 0.062                                                           # brows: thick to a sharp, high end
    brow = np.abs(Y - (0.036 + 0.030 * u - 0.006 * np.sin(u * 3.0))) - 0.0065 * np.clip(1 - u, 0, 1) ** 0.7 * ss(-0.05, 0.12, u)
    ink = np.maximum(ink, on(np.where((u < 0) | (u > 1), 1, brow)))
    grin = a / 0.040                                                                  # a mouth that smiles too far
    ml = np.abs(Y - (-0.064 + 0.020 * grin ** 2.2)) - 0.0040 * np.clip(1 - grin ** 2, 0, 1) - 0.0007
    ink = np.maximum(ink, on(np.where(grin > 1.12, 1, ml)))
    for tx in (0.0075, 0.0155, 0.0240):                                               # teeth
        ink *= 1 - 0.85 * on(np.abs(a - tx) - 0.0009) * (np.abs(Y + 0.064 - 0.020 * grin ** 2.2) < 0.003)
    red = on(np.abs(a - 0.040 - 0.004 * np.sin((0.006 - Y) * 42)) - 0.0028 * np.clip((Y + 0.055) / 0.06, 0, 1) - 0.0002) * (Y < 0.008) * (Y > -0.058)      # tears
    red = np.maximum(red, on(np.hypot(X / 0.55, (Y - 0.075) * 0.62) - 0.0120 + 0.004 * np.abs(Y - 0.075) / 0.02))     # brow mark
    red = np.maximum(red, on(np.hypot((a - 0.060) , (Y + 0.030)) - 0.0062) * 0.0)
    img = (np.stack([ink * (1 - hole), red * (1 - hole) * (1 - ink), hole], -1) * 255).astype(np.uint8)
    raw = b"".join(b"\0" + r.tobytes() for r in img)
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(os.path.join(OUT, "mask.png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 2, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))

bpy.ops.wm.read_factory_settings(use_empty=True)
for o in (shell(), horns()):
    for p in o.data.polygons:
        p.use_smooth = True
paint()
bpy.ops.object.select_all(action="SELECT")
p = os.path.join(OUT, "mask.glb")
bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_materials="NONE")
print("SAVED mask", os.path.getsize(p) // 1024, "KB")
