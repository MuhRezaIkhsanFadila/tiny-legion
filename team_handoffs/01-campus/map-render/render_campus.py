"""Peta kampus isometrik ala UNISKA Banjarmasin untuk Tiny Legion.

Renderer mesh kecil (PIL + numpy): kamera ortografis dari selatan, painter's
algorithm, Lambert + bayangan proyeksi matahari, supersampling 2x.
Hasil: PNG tanpa teks (label dipasang di Godot supaya ikut bahasa).

python3 render_campus.py OUT.png WIDTH HEIGHT [SS] [anchors.json]
"""
import json
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# ---------------------------------------------------------------- kamera
ELEV = math.radians(50.0)
YAW = math.radians(-9.0)
SUN = np.array([-0.55, -0.42, 0.72])
SUN = SUN / np.linalg.norm(SUN)
CAM_TO_VIEWER = None  # diisi di setup

W, H, SS = 3840, 1600, 2
SCALE = 10.0
CX, CY = 0.0, 0.0


def setup(width, height, ss, focus_h_m=118.0, focus_y=4.0):
    global W, H, SS, SCALE, CX, CY, CAM_TO_VIEWER
    W, H, SS = width, height, ss
    # Tinggi layar yang memuat kampus (meter proyeksi): kampus ~ 85-90% tinggi gambar.
    SCALE = (H * SS) / focus_h_m
    CX = W * SS * 0.5
    CY = H * SS * 0.5
    CY += focus_y * SCALE
    # Vektor ke arah penonton, dalam ruang dunia.
    v = np.array([0.0, -math.cos(ELEV), math.sin(ELEV)])
    c, s = math.cos(-YAW), math.sin(-YAW)
    CAM_TO_VIEWER = np.array([c * v[0] - s * v[1], s * v[0] + c * v[1], v[2]])


def rot(p):
    c, s = math.cos(YAW), math.sin(YAW)
    return (c * p[0] - s * p[1], s * p[0] + c * p[1], p[2])


def proj(p):
    x, y, z = rot(p)
    sx = CX + x * SCALE
    sy = CY - (y * math.sin(ELEV) + z * math.cos(ELEV)) * SCALE
    return (sx, sy)


def depth(p):
    x, y, z = rot(p)
    return y * math.cos(ELEV) - z * math.sin(ELEV)


def to_norm(p):
    sx, sy = proj(p)
    return (sx / (W * SS), sy / (H * SS))


# ---------------------------------------------------------------- warna
def hexc(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=float)


def shade(col, n, amb=0.58, dif=0.52):
    n = np.array(n, dtype=float)
    ln = np.linalg.norm(n)
    if ln == 0:
        return tuple(int(c) for c in col)
    n = n / ln
    k = amb + dif * max(0.0, float(np.dot(n, SUN)))
    # sedikit biru di sisi teduh supaya tidak kusam
    out = col * k
    if k < 0.8:
        out = out * 0.94 + np.array([18, 26, 40]) * (0.8 - k)
    return tuple(int(max(0, min(255, c))) for c in out)


def jitter(col, rng, amt=10):
    return np.clip(col + np.array([rng.uniform(-amt, amt) for _ in range(3)]), 0, 255)


def normal(poly):
    a, b, c = (np.array(poly[0]), np.array(poly[1]), np.array(poly[2]))
    n = np.cross(b - a, c - a)
    if np.linalg.norm(n) < 1e-9 and len(poly) > 3:
        n = np.cross(c - a, np.array(poly[3]) - a)
    return n


# ---------------------------------------------------------------- objek
class Obj:
    """Kumpulan face + decal; digambar sebagai satu unit pada urutan depth."""

    def __init__(self, key_point):
        self.faces = []  # (poly3d, rgb, kind, extra)
        self.key = key_point
        self.shadow_pts = []
        self.after = []  # callable(draw) untuk detail 2D

    def face(self, poly, col, kind='solid', extra=None, cull=True, shade_it=True, ref=None):
        # ref = titik di dalam benda; normal face diarahkan menjauhi ref.
        self.faces.append((poly, col, kind, extra, cull, ref if ref is not None else self.key))
        for p in poly:
            self.shadow_pts.append(p)

    def depth(self):
        return depth(self.key)


class _RefWrap:
    def __init__(self, o, ref):
        self.__dict__['_o'] = o
        self.__dict__['_ref'] = ref

    def face(self, poly, col, kind='solid', extra=None, cull=True, shade_it=True, ref=None):
        self._o.face(poly, col, kind, extra, cull, shade_it, ref=self._ref)

    def __getattr__(self, k):
        return getattr(self._o, k)

    def __setattr__(self, k, v):
        setattr(self._o, k, v)


def box(o, x0, y0, z0, x1, y1, z1, col, top=None, walls=True):
    pts = {
        'a': (x0, y0, z0), 'b': (x1, y0, z0), 'c': (x1, y1, z0), 'd': (x0, y1, z0),
        'e': (x0, y0, z1), 'f': (x1, y0, z1), 'g': (x1, y1, z1), 'h': (x0, y1, z1),
    }
    P = pts
    ref = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    _face = o.face
    def face(poly, col, kind):
        _face(poly, col, kind, ref=ref)
    if walls:
        face([P['d'], P['c'], P['g'], P['h']], col, 'wall')  # utara
        face([P['a'], P['d'], P['h'], P['e']], col, 'wall')  # barat
        face([P['b'], P['f'], P['g'], P['c']], col, 'wall')  # timur
        face([P['a'], P['e'], P['f'], P['b']], col, 'wall')  # selatan
    if top is not None:
        face([P['e'], P['f'], P['g'], P['h']], top, 'top')


def hip_roof(o, x0, y0, x1, y1, z, rise, col, over=0.9, along='x', tiles=True):
    o = _RefWrap(o, ((x0 + x1) / 2, (y0 + y1) / 2, z - 0.01))
    x0 -= over; y0 -= over; x1 += over; y1 += over
    if along == 'x':
        half = (y1 - y0) * 0.5
        ym = (y0 + y1) * 0.5
        r0 = (min(x0 + half, (x0 + x1) * 0.5), ym, z + rise)
        r1 = (max(x1 - half, (x0 + x1) * 0.5), ym, z + rise)
        A, B, C, D = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
        o.face([D, C, r1, r0], col, 'roof', (D, C, r0, r1))  # utara
        o.face([A, r0, D], col, 'roof', (D, A, r0, r0))  # barat
        o.face([B, C, r1], col, 'roof', (B, C, r1, r1))  # timur
        o.face([A, B, r1, r0], col, 'roof', (A, B, r0, r1))  # selatan
    else:
        half = (x1 - x0) * 0.5
        xm = (x0 + x1) * 0.5
        r0 = (xm, min(y0 + half, (y0 + y1) * 0.5), z + rise)
        r1 = (xm, max(y1 - half, (y0 + y1) * 0.5), z + rise)
        A, B, C, D = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
        o.face([A, D, r1, r0], col, 'roof', (A, D, r0, r1))  # barat
        o.face([B, r0, r1, C], col, 'roof', (B, C, r0, r1))  # timur
        o.face([D, C, r1], col, 'roof', (D, C, r1, r1))  # utara
        o.face([A, r0, B], col, 'roof', (A, B, r0, r0))  # selatan
    o.ridge = (r0, r1)
    o.ridge_col = col


def gable_roof(o, x0, y0, x1, y1, z, rise, col, over=0.6, along='x', wall_col=None):
    o = _RefWrap(o, ((x0 + x1) / 2, (y0 + y1) / 2, z - 0.01))
    x0 -= over; y0 -= over; x1 += over; y1 += over
    if along == 'x':
        ym = (y0 + y1) * 0.5
        r0, r1 = (x0, ym, z + rise), (x1, ym, z + rise)
        A, B, C, D = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
        o.face([D, C, r1, r0], col, 'roof', (D, C, r0, r1))
        o.face([A, B, r1, r0], col, 'roof', (A, B, r0, r1))
        if wall_col is not None:
            o.face([A, r0, D], wall_col, 'wall')
            o.face([B, C, r1], wall_col, 'wall')
    else:
        xm = (x0 + x1) * 0.5
        r0, r1 = (xm, y0, z + rise), (xm, y1, z + rise)
        A, B, C, D = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
        o.face([A, D, r1, r0], col, 'roof', (A, D, r0, r1))
        o.face([B, r0, r1, C], col, 'roof', (B, C, r0, r1))
        if wall_col is not None:
            o.face([A, r0, B], wall_col, 'wall')
            o.face([D, C, r1], wall_col, 'wall')
    o.ridge = (r0, r1)
    o.ridge_col = col


def wall_quads_south(o, x0, x1, y, z0, z1, col, eps=0.06):
    o.face([(x0, y - eps, z0), (x0, y - eps, z1), (x1, y - eps, z1), (x1, y - eps, z0)], col, 'deco')


def wall_quads_x(o, x, y0, y1, z0, z1, col, sign, eps=0.06):
    xx = x + sign * eps
    if sign > 0:
        o.face([(xx, y0, z0), (xx, y0, z1), (xx, y1, z1), (xx, y1, z0)][::-1], col, 'deco')
    else:
        o.face([(xx, y0, z0), (xx, y0, z1), (xx, y1, z1), (xx, y1, z0)], col, 'deco')


def wall_quads_north(o, x0, x1, y, z0, z1, col, eps=0.06):
    o.face([(x1, y + eps, z0), (x1, y + eps, z1), (x0, y + eps, z1), (x0, y + eps, z0)], col, 'deco')


# ---------------------------------------------------------------- palet
CREAM = hexc('ece4cf')
CREAM2 = hexc('e3d8bd')
TERRA = hexc('b9553a')
TERRA2 = hexc('a84a33')
TERRA3 = hexc('c4643f')
GLASS = hexc('2b3a4a')
VERANDA = hexc('6e6658')
PILLAR = hexc('f4efe2')
GREEN_UNI = hexc('1f8a4c')
DOME = hexc('2fa36a')
ZINC = hexc('9aa3a8')
ROAD = hexc('4a4d52')
PAVE = hexc('a7a196')
GRASS = hexc('6f9a4a')


def campus_wing(objs, x0, y0, x1, y1, faces_dir, rng, storeys=2, roof_col=TERRA, wall_col=CREAM,
                along='x', accent=False):
    """Gedung kuliah panjang dua lantai: selasar bawah, jendela atas, atap limas genteng."""
    zf = 3.7
    H = zf * storeys + 0.4
    o = Obj(((x0 + x1) / 2, (y0 + y1) / 2, H * 0.5))
    box(o, x0, y0, 0, x1, y1, H, wall_col)
    # plint/lantai
    box(o, x0 - 0.4, y0 - 0.4, 0, x1 + 0.4, y1 + 0.4, 0.35, hexc('8d8576'))

    def facade(axis_lo, axis_hi, put, length):
        n = max(2, int(length / 3.6))
        step = (axis_hi - axis_lo) / n
        # selasar lantai dasar
        put(axis_lo + 0.3, axis_hi - 0.3, 0.35, zf - 0.35, VERANDA)
        for s in range(storeys):
            zb = s * zf
            # lis lantai
            put(axis_lo, axis_hi, zb + zf - 0.35, zb + zf - 0.05, hexc('d2c7aa'))
            if s >= 1:
                for i in range(n):
                    a = axis_lo + i * step + step * 0.2
                    b = axis_lo + (i + 1) * step - step * 0.2
                    put(a, b, zb + 0.9, zb + zf - 1.0, hexc('59544a'))
                    put(a + 0.12, b - 0.12, zb + 1.0, zb + zf - 1.1,
                        GLASS if rng.random() > 0.18 else hexc('3f5c70'))
                    put((a + b) / 2 - 0.05, (a + b) / 2 + 0.05, zb + 1.0, zb + zf - 1.1, hexc('59544a'))
        # tiang selasar
        for i in range(n + 1):
            a = axis_lo + i * step
            put(a - 0.22, a + 0.22, 0.35, zf - 0.35, PILLAR)
        # pintu-pintu ruang kelas di dalam selasar
        for i in range(n):
            a = axis_lo + i * step + step * 0.38
            put(a, a + 1.0, 0.35, 2.5, hexc('4a3a2c'))
        # bayangan atap di dinding atas
        put(axis_lo, axis_hi, H - 0.7, H, hexc('8a7f6a'))

    if faces_dir in ('s', 'both_y'):
        facade(x0, x1, lambda a, b, z0, z1, c: wall_quads_south(o, a, b, y0, z0, z1, c), x1 - x0)
    if faces_dir in ('n', 'both_y'):
        facade(x0, x1, lambda a, b, z0, z1, c: wall_quads_north(o, a, b, y1, z0, z1, c), x1 - x0)
    if faces_dir == 'e':
        facade(y0, y1, lambda a, b, z0, z1, c: wall_quads_x(o, x1, a, b, z0, z1, c, +1), y1 - y0)
    if faces_dir == 'w':
        facade(y0, y1, lambda a, b, z0, z1, c: wall_quads_x(o, x0, a, b, z0, z1, c, -1), y1 - y0)
    # dinding ujung (selatan) untuk sayap barat/timur: jendela kecil
    if faces_dir in ('e', 'w'):
        for s in range(1, storeys):
            zb = s * zf
            wall_quads_south(o, x0 + 2.5, x1 - 2.5, y0, zb + 1.0, zb + zf - 1.1, GLASS)
    if accent:
        # papan hijau khas kampus Islam di atas pintu utama
        mx = (x0 + x1) / 2
        if faces_dir in ('s', 'both_y'):
            wall_quads_south(o, mx - 4, mx + 4, y0, zf - 0.3, zf + 0.6, GREEN_UNI, eps=0.12)
    hip_roof(o, x0, y0, x1, y1, H, min(4.2, (min(x1 - x0, y1 - y0)) * 0.42), roof_col,
             along=along)
    o.roof_top = H
    objs.append(o)
    return o


def portico(objs, mx, y0, H, wall=CREAM):
    """Gerbang/lobi bergevel di tengah sayap utara: pintu masuk utama."""
    o = Obj((mx, y0 - 3, H * 0.5))
    box(o, mx - 6, y0 - 5.5, 0, mx + 6, y0 + 0.5, H + 1.2, wall)
    for i in range(5):
        x = mx - 4.8 + i * 2.4
        box(o, x - 0.35, y0 - 5.9, 0.3, x + 0.35, y0 - 5.2, H + 1.0, PILLAR)
    wall_quads_south(o, mx - 2, mx + 2, y0 - 5.5, 0.3, 3.3, hexc('3b2e22'))
    wall_quads_south(o, mx - 4.5, mx + 4.5, y0 - 5.5, H - 0.6, H + 0.8, GREEN_UNI, eps=0.5)
    gable_roof(o, mx - 6, y0 - 5.5, mx + 6, y0 + 0.5, H + 1.2, 3.6, TERRA3, along='y', wall_col=CREAM2)
    objs.append(o)
    return o


def mosque(objs, x0, y0, x1, y1, rng, minaret=None, west_windows=False):
    o = Obj(((x0 + x1) / 2, (y0 + y1) / 2, 4))
    Hh = 6.8
    box(o, x0 - 1, y0 - 1, 0, x1 + 1, y1 + 1, 0.6, hexc('d9d2c0'), top=hexc('cfc8b4'))
    box(o, x0, y0, 0.6, x1, y1, Hh, CREAM, top=hexc('d8cfb6'))
    # lengkung jendela muka
    n = 5
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w + w * 0.25
        wall_quads_south(o, a, a + w * 0.5, y0, 1.6, 5.2, hexc('2e4a3c'))
        wall_quads_south(o, a + w * 0.05, a + w * 0.45, y0, 5.2, 5.7, hexc('2e4a3c'))
    for i in range(4):
        a = y0 + i * (y1 - y0) / 4 + 1.2
        wall_quads_x(o, x1, a, a + 2.0, 1.6, 5.2, hexc('2e4a3c'), +1)
    if west_windows:
        for i in range(4):
            a = y0 + i * (y1 - y0) / 4 + 1.2
            wall_quads_x(o, x0, a, a + 2.0, 1.6, 5.2, hexc('2e4a3c'), -1)
        wall_quads_x(o, x0, y0, y1, Hh - 0.6, Hh - 0.2, GREEN_UNI, -1)
    wall_quads_south(o, x0, x1, y0, Hh - 0.6, Hh - 0.2, GREEN_UNI)
    # drum + kubah
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    R = min(x1 - x0, y1 - y0) * 0.30
    seg = 28
    drum_h = 1.6
    for i in range(seg):
        a0 = 2 * math.pi * i / seg
        a1 = 2 * math.pi * (i + 1) / seg
        p0 = (cx + R * 1.05 * math.cos(a0), cy + R * 1.05 * math.sin(a0))
        p1 = (cx + R * 1.05 * math.cos(a1), cy + R * 1.05 * math.sin(a1))
        o.face([(p0[0], p0[1], Hh), (p1[0], p1[1], Hh), (p1[0], p1[1], Hh + drum_h), (p0[0], p0[1], Hh + drum_h)][::-1],
               CREAM2, 'wall', ref=(cx, cy, Hh + 0.8))
    base = Hh + drum_h
    lat = 10
    for j in range(lat):
        t0 = math.pi / 2 * j / lat
        t1 = math.pi / 2 * (j + 1) / lat
        for i in range(seg):
            a0 = 2 * math.pi * i / seg
            a1 = 2 * math.pi * (i + 1) / seg

            def sp(t, a):
                # kubah sedikit bawang: radius membesar sedikit di bawah
                rr = R * math.cos(t) * (1.0 + 0.08 * math.sin(2 * t))
                return (cx + rr * math.cos(a), cy + rr * math.sin(a), base + R * 1.15 * math.sin(t))
            q = [sp(t0, a0), sp(t0, a1), sp(t1, a1), sp(t1, a0)]
            if j == lat - 1:
                q = [sp(t0, a0), sp(t0, a1), sp(t1, a0)]
            o.face(q, DOME, 'dome', ref=(cx, cy, base))
    o.finial = (cx, cy, base + R * 1.15 + 1.6)
    # kubah sudut kecil
    for (qx, qy) in ((x0 + 1.5, y0 + 1.5), (x1 - 1.5, y0 + 1.5)):
        r = 1.3
        for i in range(12):
            a0 = 2 * math.pi * i / 12
            a1 = 2 * math.pi * (i + 1) / 12
            for j in range(4):
                t0 = math.pi / 2 * j / 4
                t1 = math.pi / 2 * (j + 1) / 4

                def sp2(t, a):
                    return (qx + r * math.cos(t) * math.cos(a), qy + r * math.cos(t) * math.sin(a), Hh + 0.8 + r * 1.3 * math.sin(t))
                o.face([sp2(t0, a0), sp2(t0, a1), sp2(t1, a1), sp2(t1, a0)], DOME, 'dome', ref=(qx, qy, Hh + 0.8))
        box(o, qx - 1.2, qy - 1.2, Hh, qx + 1.2, qy + 1.2, Hh + 0.8, CREAM2)
    objs.append(o)

    # menara
    mx, my = minaret if minaret is not None else (x0 - 3.5, y0 - 3.5)
    m = Obj((mx, my, 10))
    box(m, mx - 1.4, my - 1.4, 0, mx + 1.4, my + 1.4, 18, CREAM)
    for k in range(4):
        wall_quads_south(m, mx - 0.4, mx + 0.4, my - 1.4, 4 + k * 3.5, 5.6 + k * 3.5, hexc('2e4a3c'))
    box(m, mx - 2.0, my - 2.0, 18, mx + 2.0, my + 2.0, 18.6, hexc('d8cfb6'), top=hexc('cfc6ad'))
    box(m, mx - 1.2, my - 1.2, 18.6, mx + 1.2, my + 1.2, 21, CREAM2)
    r = 1.45
    for i in range(16):
        a0 = 2 * math.pi * i / 16
        a1 = 2 * math.pi * (i + 1) / 16
        for j in range(6):
            t0 = j / 6
            t1 = (j + 1) / 6

            def on(t, a):
                rr = r * math.sin(math.pi * (0.25 + 0.75 * (1 - t))) * (1 - t) ** 0.4 + 0.02
                return (mx + rr * math.cos(a), my + rr * math.sin(a), 21 + 3.4 * t)
            m.face([on(t0, a0), on(t0, a1), on(t1, a1), on(t1, a0)], DOME, 'dome', ref=(mx, my, 21.5))
    m.finial = (mx, my, 25.6)
    objs.append(m)
    return o


def house(objs, rng, x, y, w, d, along):
    hgt = rng.uniform(3.2, 4.2) * rng.choice([1, 1, 1, 2])
    roof_kind = rng.random()
    roof_col = rng.choice([TERRA, TERRA2, TERRA3, ZINC, ZINC, hexc('7f8a8f'), hexc('5d7f9b'),
                           hexc('3f7a6a'), hexc('8a4d3a'), hexc('b0b4b2')])
    roof_col = jitter(roof_col, rng, 12)
    wall_col = jitter(rng.choice([hexc('e9e3d6'), hexc('dcd3bf'), hexc('cfd8d6'), hexc('e6d7b8'),
                                  hexc('f0ece2'), hexc('c9cfc0')]), rng, 8)
    o = Obj((x + w / 2, y + d / 2, hgt / 2))
    o.is_house = True
    box(o, x, y, 0, x + w, y + d, hgt, wall_col)
    # jendela kecil di muka selatan
    for i in range(max(1, int(w / 3))):
        a = x + 0.8 + i * 3
        if a + 1.2 < x + w - 0.4:
            wall_quads_south(o, a, a + 1.2, y, 1.0, 2.2, hexc('3a4048'))
    if hgt > 5:
        for i in range(max(1, int(w / 3))):
            a = x + 0.8 + i * 3
            if a + 1.2 < x + w - 0.4:
                wall_quads_south(o, a, a + 1.2, y, hgt / 2 + 1.0, hgt / 2 + 2.2, hexc('3a4048'))
    rise = min(w, d) * rng.uniform(0.28, 0.4)
    if roof_kind < 0.45:
        hip_roof(o, x, y, x + w, y + d, hgt, rise, roof_col, over=0.5, along=along)
    elif roof_kind < 0.9:
        gable_roof(o, x, y, x + w, y + d, hgt, rise, roof_col, over=0.5, along=along, wall_col=wall_col)
    else:
        box(o, x, y, hgt, x + w, y + d, hgt + 0.4, wall_col, top=jitter(hexc('8f8f88'), rng, 10))
    objs.append(o)


class Tree:
    def __init__(self, x, y, r, rng, h=None, palm=False):
        self.x, self.y, self.r = x, y, r
        self.h = h if h is not None else r * 1.5 + 2.0
        self.rng = random.Random(rng.random())
        self.key = (x, y, self.h)
        self.palm = palm
        self.shadow_pts = None

    def depth(self):
        return depth((self.x, self.y, 0.0))


# ---------------------------------------------------------------- gambar
def poly2d(poly3d):
    return [proj(p) for p in poly3d]


def draw_roof_tiles(img, poly3d, extra, col_rgb):
    """Garis genteng: course sejajar lisplang + kolom tegak lurus, di-mask ke face."""
    pts = poly2d(poly3d)
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    bx0, by0 = int(min(xs)) - 2, int(min(ys)) - 2
    bx1, by1 = int(max(xs)) + 3, int(max(ys)) + 3
    if bx1 - bx0 < 6 or by1 - by0 < 6:
        return
    layer = Image.new('RGBA', (bx1 - bx0, by1 - by0), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    e0, e1, t0, t1 = [np.array(p, dtype=float) for p in extra]
    slope_len = np.linalg.norm((t0 + t1) / 2 - (e0 + e1) / 2)
    eave_len = np.linalg.norm(e1 - e0)
    dark = tuple(int(c * 0.72) for c in col_rgb) + (150,)
    lite = tuple(min(255, int(c * 1.12)) for c in col_rgb) + (70,)
    lw = max(1, int(SCALE * 0.05))
    n_course = max(2, int(slope_len / 0.42))
    for k in range(1, n_course):
        v = k / n_course
        a = e0 + (t0 - e0) * v
        b = e1 + (t1 - e1) * v
        pa, pb = proj(a), proj(b)
        d.line([(pa[0] - bx0, pa[1] - by0), (pb[0] - bx0, pb[1] - by0)], fill=dark, width=lw)
        pa2 = proj(a + (t0 - e0) / n_course * 0.18)
        pb2 = proj(b + (t1 - e1) / n_course * 0.18)
        d.line([(pa2[0] - bx0, pa2[1] - by0), (pb2[0] - bx0, pb2[1] - by0)], fill=lite, width=lw)
    # kolom genteng: tegak lurus lisplang
    if eave_len > 0:
        eave_dir = (e1 - e0) / eave_len
        mid_e = (e0 + e1) / 2
        mid_t = (t0 + t1) / 2
        up = mid_t - mid_e
        up = up - eave_dir * np.dot(up, eave_dir)
        n_col = int(eave_len / 0.32)
        colc = tuple(int(c * 0.82) for c in col_rgb) + (60,)
        for k in range(1, n_col):
            p0 = e0 + eave_dir * (eave_len * k / n_col)
            p1 = p0 + up * 1.02
            a, b = proj(p0), proj(p1)
            d.line([(a[0] - bx0, a[1] - by0), (b[0] - bx0, b[1] - by0)], fill=colc, width=max(1, lw - 1))
    mask = Image.new('L', layer.size, 0)
    ImageDraw.Draw(mask).polygon([(p[0] - bx0, p[1] - by0) for p in pts], fill=255)
    alpha = np.minimum(np.array(layer)[:, :, 3], np.array(mask))
    arr = np.array(layer)
    arr[:, :, 3] = alpha
    img.alpha_composite(Image.fromarray(arr), (bx0, by0))


def draw_obj(img, d, o):
    faces = []
    for (poly, col, kind, extra, cull, ref) in o.faces:
        n = normal(poly)
        c0 = np.mean(np.array(poly, dtype=float), axis=0)
        if ref is not None and np.dot(n, c0 - np.array(ref, dtype=float)) < 0:
            n = -n
        if cull and np.dot(n, CAM_TO_VIEWER) <= 1e-6:
            continue
        c = np.mean(np.array(poly), axis=0)
        bias = {'wall': 0.0, 'deco': -0.05, 'roof': -0.4, 'top': -0.3, 'dome': -0.6}.get(kind, 0)
        faces.append((depth(c) + bias, poly, col, kind, extra, n))
    # deco selalu setelah dinding induknya: urutkan dinding/roof per depth, deco tetap urutan input
    walls = [f for f in faces if f[3] != 'deco']
    decos = [f for f in faces if f[3] == 'deco']
    walls.sort(key=lambda f: -f[0])
    roofs = [f for f in walls if f[3] in ('roof', 'dome')]
    solid = [f for f in walls if f[3] not in ('roof', 'dome')]
    for f in solid:
        _, poly, col, kind, extra, n = f
        rgb = shade(col, n)
        d.polygon(poly2d(poly), fill=rgb)
        if kind == 'wall':
            # gelap di kaki dinding (AO)
            zs = [p[2] for p in poly]
            if max(zs) - min(zs) > 1.2 and min(zs) <= 0.7:
                band = [(p[0], p[1], min(p[2], 0.9)) for p in poly]
                d.polygon(poly2d(band), fill=tuple(int(c * 0.86) for c in rgb))
    for f in decos:
        _, poly, col, kind, extra, n = f
        d.polygon(poly2d(poly), fill=shade(col, n, amb=0.66, dif=0.4))
    for f in roofs:
        _, poly, col, kind, extra, n = f
        rgb = shade(col, n, amb=0.55, dif=0.6)
        d.polygon(poly2d(poly), fill=rgb)
        if kind == 'roof' and extra is not None and SCALE > 7:
            draw_roof_tiles(img, poly, extra, rgb)
            d = ImageDraw.Draw(img)
    # bubungan + lisplang
    if hasattr(o, 'ridge'):
        r0, r1 = o.ridge
        rc = tuple(int(min(255, c * 1.05)) for c in o.ridge_col)
        d.line([proj(r0), proj(r1)], fill=tuple(int(c * 0.6) for c in rc), width=max(2, int(SCALE * 0.28)))
        d.line([proj(r0), proj(r1)], fill=rc, width=max(1, int(SCALE * 0.14)))
    for f in roofs:
        _, poly, col, kind, extra, n = f
        if kind == 'roof' and extra is not None:
            e0, e1 = extra[0], extra[1]
            d.line([proj(e0), proj(e1)], fill=(236, 230, 214), width=max(1, int(SCALE * 0.12)))
    if hasattr(o, 'finial'):
        fx, fy, fz = o.finial
        a = proj((fx, fy, fz - 1.6)); b = proj((fx, fy, fz))
        d.line([a, b], fill=(225, 185, 80), width=max(2, int(SCALE * 0.18)))
        rr = SCALE * 0.35
        d.ellipse([b[0] - rr, b[1] - rr, b[0] + rr, b[1] + rr], fill=(240, 200, 90))
    return d


def draw_tree(img, t):
    rng = t.rng
    cx, cy = proj((t.x, t.y, t.h))
    r = t.r * SCALE
    base = proj((t.x, t.y, 0))
    d = ImageDraw.Draw(img)
    d.line([base, (cx, cy + r * 0.3)], fill=(92, 70, 52), width=max(2, int(SCALE * 0.35)))
    if t.palm:
        for k in range(9):
            a = 2 * math.pi * k / 9 + rng.uniform(-0.2, 0.2)
            ex = cx + math.cos(a) * r * 1.2
            ey = cy + math.sin(a) * r * 0.65 + r * 0.25
            d.line([(cx, cy), ((cx + ex) / 2, min(cy, ey) - r * 0.15), (ex, ey)],
                   fill=(56, 120, 62), width=max(2, int(SCALE * 0.5)), joint='curve')
        return
    leaf = np.array(rng.choice([(64, 116, 58), (58, 108, 60), (74, 124, 54), (52, 100, 64)]), dtype=float)
    blobs = []
    for k in range(9):
        a = rng.uniform(0, 2 * math.pi)
        dd = rng.uniform(0.0, 0.55) * r
        blobs.append((cx + math.cos(a) * dd, cy + math.sin(a) * dd * 0.75, r * rng.uniform(0.45, 0.68)))
    for (bx, by, br) in blobs:
        c = tuple(int(v * 0.62) for v in leaf)
        d.ellipse([bx - br, by - br * 0.92 + r * 0.08, bx + br, by + br * 0.92 + r * 0.08], fill=c)
    for (bx, by, br) in blobs:
        c = tuple(int(v * 0.9) for v in leaf)
        d.ellipse([bx - br * 0.92, by - br * 0.86, bx + br * 0.92, by + br * 0.8], fill=c)
    for (bx, by, br) in blobs:
        c = tuple(int(min(255, v * 1.22)) for v in leaf)
        hx, hy = bx - br * 0.28, by - br * 0.3
        d.ellipse([hx - br * 0.5, hy - br * 0.42, hx + br * 0.5, hy + br * 0.42], fill=c)
    for _ in range(int(14 + r / 4)):
        a = rng.uniform(0, 2 * math.pi)
        dd = rng.uniform(0.1, 0.9) * r
        px, py = cx + math.cos(a) * dd - r * 0.15, cy + math.sin(a) * dd * 0.7 - r * 0.2
        pr = r * rng.uniform(0.05, 0.12)
        d.ellipse([px - pr, py - pr, px + pr, py + pr], fill=tuple(int(min(255, v * 1.38)) for v in leaf))


def hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def ground_shadow(p):
    x, y, z = p
    k = z / SUN[2]
    return (x - SUN[0] * k, y - SUN[1] * k, 0.0)


# ---------------------------------------------------------------- dunia
def build_world(seed=7):
    rng = random.Random(seed)
    np.random.seed(seed)
    objs = []
    trees = []
    decals = []  # (poly3d, rgb) urutan gambar

    def decal(poly, rgb):
        decals.append(([(p[0], p[1], 0.0) for p in poly], tuple(int(c) for c in rgb)))

    def rect(x0, y0, x1, y1, rgb):
        decal([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], rgb)

    # --- jalan & sungai
    rect(-400, -400, 400, 400, hexc('7c8a62'))  # tanah dasar
    road_s = (-78, -66)   # jalan raya depan kampus
    road_w = (-102, -92)
    road_e = (90, 98)
    rect(-400, road_s[0], 400, road_s[1], ROAD)
    rect(road_w[0], -400, road_w[1], 400, ROAD)
    rect(road_e[0], -400, road_e[1], 400, hexc('55585c'))
    # trotoar
    rect(-400, road_s[1], 400, road_s[1] + 1.6, hexc('b9b3a6'))
    rect(-400, road_s[0] - 1.6, 400, road_s[0], hexc('b9b3a6'))
    # marka
    x = -400
    while x < 400:
        rect(x, (road_s[0] + road_s[1]) / 2 - 0.12, x + 3, (road_s[0] + road_s[1]) / 2 + 0.12, (235, 232, 220))
        x += 7
    y = -400
    while y < 400:
        rect((road_w[0] + road_w[1]) / 2 - 0.12, y, (road_w[0] + road_w[1]) / 2 + 0.12, y + 3, (235, 232, 220))
        y += 7
    # sungai/handil di utara (Banjarmasin kota seribu sungai)
    riv = (78, 92)
    rect(-400, riv[0] - 1.2, 400, riv[1] + 1.2, hexc('8a8270'))
    rect(-400, riv[0], 400, riv[1], hexc('4f7f86'))
    for k in range(60):
        xx = rng.uniform(-260, 260)
        yy = rng.uniform(riv[0] + 1, riv[1] - 1)
        rect(xx, yy, xx + rng.uniform(4, 12), yy + 0.18, hexc('7fb0b2'))
    # jembatan kecil
    rect(-6, riv[0] - 2, 2, riv[1] + 2, hexc('9b8f7a'))

    # --- area kampus
    QX0, QX1, QY0, QY1 = -66, 66, -52, 52
    rect(QX0 - 4, QY0 - 6, QX1 + 4, QY1 + 4, hexc('b3ab9b'))      # pelataran luar
    # halaman tengah: paving + lapangan
    CX0, CX1, CY0, CY1 = -51, 51, -37, 37
    rect(CX0, CY0, CX1, CY1, PAVE)
    for k in range(0, 900):
        xx = rng.uniform(CX0, CX1); yy = rng.uniform(CY0, CY1)
        rect(xx, yy, xx + rng.uniform(0.4, 2.2), yy + rng.uniform(0.3, 1.4), jitter(PAVE, rng, 9))
    # lapangan utama (futsal/upacara) di tengah
    LX0, LX1, LY0, LY1 = -17, 17, -10, 10
    rect(LX0 - 1.5, LY0 - 1.5, LX1 + 1.5, LY1 + 1.5, hexc('d9d4c6'))
    rect(LX0, LY0, LX1, LY1, hexc('3f8f63'))
    rect(LX0, LY0, LX1, (LY0 + LY1) / 2, hexc('3a875c'))
    lw = 0.22
    for (a, b, c, e) in ((LX0, LY0, LX1, LY0 + lw), (LX0, LY1 - lw, LX1, LY1), (LX0, LY0, LX0 + lw, LY1),
                         (LX1 - lw, LY0, LX1, LY1), (-lw / 2, LY0, lw / 2, LY1)):
        rect(a, b, c, e, (240, 240, 232))
    cir = [(math.cos(t) * 3.2, math.sin(t) * 3.2) for t in np.linspace(0, 2 * math.pi, 40)]
    cir2 = [(math.cos(t) * 2.98, math.sin(t) * 2.98) for t in np.linspace(0, 2 * math.pi, 40)]
    decal(cir, (240, 240, 232)); decal(cir2, hexc('3d8b60'))
    for sx in (-1, 1):
        rect(sx * LX1 - (6 if sx > 0 else 0), -4.5, sx * LX1 + (6 if sx < 0 else 0), 4.5, (240, 240, 232))
        rect(sx * LX1 - (5.78 if sx > 0 else -0.22), -4.28, sx * LX1 + (5.78 if sx < 0 else -0.22), 4.28,
             hexc('3f8f63'))
    # parkiran motor: baris-baris rapat di utara & selatan lapangan
    moto_cols = [hexc('1e1e22'), hexc('2b2d33'), hexc('b5241f'), hexc('e8e8e8'), hexc('2357a8'),
                 hexc('111111'), hexc('6d6f73'), hexc('c9c9c9'), hexc('1d4f91')]
    for (yy0, yy1) in ((14, 33), (-33, -15)):
        y = yy0
        while y < yy1:
            x = CX0 + 4
            while x < CX1 - 4:
                if rng.random() < 0.86:
                    c = jitter(rng.choice(moto_cols), rng, 10)
                    ox = x + rng.uniform(-0.1, 0.1)
                    rect(ox, y, ox + 0.62, y + 1.85, c * 0.6)
                    rect(ox + 0.12, y + 0.4, ox + 0.5, y + 1.3, c)
                x += 0.95
            y += 3.4
    # lajur parkir (garis)
    for yy in (13.4, -14.4):
        rect(CX0 + 3, yy, CX1 - 3, yy + 0.2, (236, 232, 214))
    # taman kecil
    for (gx, gy) in ((-40, 0), (40, 0)):
        rect(gx - 7, gy - 6, gx + 7, gy + 6, GRASS)
        rect(gx - 7, gy - 6, gx + 7, gy - 5.6, hexc('cfc7b4'))

    # --- gedung kampus (keliling, atap genteng merah)
    WINGD = 14
    north = [campus_wing(objs, -66, QY1 - WINGD, -10, QY1, 's', rng, roof_col=TERRA, along='x'),
             campus_wing(objs, 10, QY1 - WINGD, 66, QY1, 's', rng, roof_col=TERRA2, along='x'),
             campus_wing(objs, -10, QY1 - WINGD + 1, 10, QY1 + 2, 's', rng, storeys=3, roof_col=TERRA3,
                         along='x', accent=True)]
    portico(objs, 0, QY1 - WINGD + 1, 3.7 * 2 + 0.4)
    west = [campus_wing(objs, QX0, -38, QX0 + WINGD, -2, 'e', rng, roof_col=TERRA2, along='y'),
            campus_wing(objs, QX0, -2, QX0 + WINGD, QY1 - WINGD, 'e', rng, roof_col=TERRA, along='y')]
    east = [campus_wing(objs, QX1 - WINGD, -38, QX1, 2, 'w', rng, roof_col=TERRA, along='y'),
            campus_wing(objs, QX1 - WINGD, 2, QX1, QY1 - WINGD, 'w', rng, roof_col=TERRA3, along='y')]
    south = [campus_wing(objs, -46, QY0, 10, QY0 + WINGD, 'both_y', rng, roof_col=TERRA, along='x',
                         accent=True),
             campus_wing(objs, 10, QY0, QX1, QY0 + WINGD, 'both_y', rng, roof_col=TERRA2, along='x')]
    msj = mosque(objs, -64, -62, -48, -44, rng)
    # selasar beratap penghubung sudut (koridor)
    for (x0, y0, x1, y1, al) in ((QX0 + WINGD, QY1 - WINGD - 3, QX0 + WINGD + 3, QY1 - WINGD, 'x'),
                                 (QX1 - WINGD - 3, QY1 - WINGD - 3, QX1 - WINGD, QY1 - WINGD, 'x'),
                                 (QX1 - WINGD - 3, QY0 + WINGD, QX1 - WINGD, QY0 + WINGD + 3, 'x')):
        o = Obj(((x0 + x1) / 2, (y0 + y1) / 2, 1.5))
        for (px, py) in ((x0 + 0.3, y0 + 0.3), (x1 - 0.3, y0 + 0.3)):
            box(o, px - 0.2, py - 0.2, 0, px + 0.2, py + 0.2, 3.0, PILLAR)
        gable_roof(o, x0, y0, x1, y1, 3.0, 0.9, TERRA2, over=0.3, along=al)
        objs.append(o)
    # pos satpam + gerbang
    g = Obj((20, -60, 2))
    box(g, 16, -61.5, 0, 22, -57.5, 3.2, CREAM)
    wall_quads_south(g, 17, 21, -61.5, 1.0, 2.2, GLASS)
    hip_roof(g, 16, -61.5, 22, -57.5, 3.2, 1.6, TERRA3, over=0.5)
    objs.append(g)
    for gx in (26, 40):
        p = Obj((gx, -63, 2))
        box(p, gx - 0.8, -63.8, 0, gx + 0.8, -62.2, 4.6, CREAM, top=GREEN_UNI)
        objs.append(p)
    # pagar depan
    fence = Obj((0, -64, 0.6))
    box(fence, -70, -64.3, 0, 24, -64.0, 1.2, hexc('d9d1bd'), top=hexc('b9ad92'))
    box(fence, 42, -64.3, 0, 70, -64.0, 1.2, hexc('d9d1bd'), top=hexc('b9ad92'))
    objs.append(fence)
    # jalan masuk dari gerbang ke halaman (celah sayap selatan barat)
    rect(26, -64, 40, QY0, hexc('a29b8d'))
    rect(-51, -52, -46, -37, hexc('a29b8d'))
    # tiang bendera di lapangan
    fl = Obj((0, -12.5, 5))
    box(fl, -0.12, -12.6, 0, 0.12, -12.4, 10.5, hexc('e8e8e8'))
    fl.face([(0.12, -12.5, 10.4), (0.12, -12.5, 9.4), (2.6, -12.5, 9.4), (2.6, -12.5, 10.4)], hexc('d8262b'), 'deco', cull=False)
    fl.face([(0.12, -12.5, 9.4), (0.12, -12.5, 8.4), (2.6, -12.5, 8.4), (2.6, -12.5, 9.4)], hexc('f4f4f4'), 'deco', cull=False)
    objs.append(fl)

    # --- pohon kampus
    for (tx, ty, tr) in ((-28, -24, 4.6), (-12, -27, 5.2), (8, -25, 4.4), (26, -26, 5.0), (-36, 22, 3.8),
                         (34, 24, 4.0), (-44, -8, 3.4), (44, 6, 3.6), (-44, 8, 3.0), (44, -10, 3.2)):
        trees.append(Tree(tx, ty, tr, rng))
    for k in range(9):
        trees.append(Tree(-20 + k * 7 + rng.uniform(-1, 1), -63.6 + 0.3, rng.uniform(2.0, 2.8), rng))
    trees.append(Tree(-46, -58, 2.2, rng, palm=True))
    trees.append(Tree(-68, -46, 2.0, rng, palm=True))

    # --- permukiman sekitar
    def neighborhood(x0, y0, x1, y1, dense=1.0):
        y = y0
        while y < y1 - 6:
            d = rng.uniform(8, 13)
            x = x0
            along = 'x' if rng.random() < 0.5 else 'y'
            while x < x1 - 5:
                w = rng.uniform(6, 11)
                if rng.random() < 0.9 * dense and x + w <= x1 and y + d <= y1:
                    house(objs, rng, x + rng.uniform(0, 0.6), y + rng.uniform(0, 0.8), w - 0.9, d - 1.0,
                          'x' if w > d else 'y')
                elif rng.random() < 0.6:
                    trees.append(Tree(x + w / 2, y + d / 2, rng.uniform(2.2, 3.8), rng))
                x += w + rng.uniform(0.4, 1.6)
            y += d + rng.uniform(1.2, 3.0)
            if rng.random() < 0.25:
                rect(x0, y - 2.2, x1, y - 0.4, hexc('8d8c86'))  # gang
    neighborhood(-300, road_s[1] + 3, road_w[0] - 2, riv[0] - 2)
    neighborhood(road_w[1] + 2, road_s[1] + 3, QX0 - 8, riv[0] - 2)
    neighborhood(QX1 + 6, road_s[1] + 3, road_e[0] - 2, riv[0] - 2, 0.8)
    neighborhood(road_e[1] + 2, road_s[1] + 3, 300, riv[0] - 2)
    neighborhood(-300, -200, 300, road_s[0] - 3)
    neighborhood(-300, riv[1] + 3, 300, 220)
    neighborhood(QX0 + 2, QY1 + 6, QX1 - 2, riv[0] - 2, 0.9)

    # buang rumah/pohon yang menabrak kampus
    def inside_campus(px, py):
        return (QX0 - 8 < px < QX1 + 6 and QY0 - 12 < py < QY1 + 5)

    objs = [o for o in objs if not (getattr(o, 'is_house', False) and inside_campus(o.key[0], o.key[1]))]
    trees = [t for t in trees if not (QX0 - 1 < t.x < QX1 + 1 and QY0 - 1 < t.y < QY1 + 1
                                      and not (CX0 < t.x < CX1 and CY0 < t.y < CY1)) or t.y < -60]

    anchors = {
        'Hukum': (0, QY1 - 4, 3.7 * 3 + 0.4 + 3.5),
        'FISIP': (QX0 + 7, 8, 7.8 + 3.5),
        'Studi Islam': (QX1 - 7, -8, 7.8 + 3.5),
        'FTI': (-18, QY0 + 7, 7.8 + 3.5),
        'Lapangan Utama': (0, 0, 0.5),
        'Masjid': (-56, -53, 16),
    }
    return objs, trees, decals, anchors


def render(out, width, height, ss=2, anchors_out=None, focus_h=118.0, focus_y=4.0, seed=7):
    setup(width, height, ss, focus_h, focus_y)
    objs, trees, decals, anchors = build_world(seed)
    Wp, Hp = W * SS, H * SS
    img = Image.new('RGBA', (Wp, Hp), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for poly, rgb in decals:
        d.polygon(poly2d(poly), fill=rgb)
    # tekstur rumput/tanah halus
    noise = (np.random.rand(Hp // 8 + 1, Wp // 8 + 1) * 255).astype(np.uint8)
    nimg = Image.fromarray(noise).resize((Wp, Hp), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3 * SS))
    narr = (np.array(nimg).astype(np.float32) - 128.0) / 128.0
    base = np.array(img).astype(np.float32)
    base[:, :, :3] *= (1.0 + narr[:, :, None] * 0.05)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))

    # bayangan
    sh = Image.new('L', (Wp, Hp), 0)
    sd = ImageDraw.Draw(sh)
    for o in objs:
        pts = [ground_shadow(p) for p in o.shadow_pts] + [(p[0], p[1], 0.0) for p in o.shadow_pts]
        h2 = hull([proj(p) for p in pts])
        if len(h2) >= 3:
            sd.polygon(h2, fill=255)
    for t in trees:
        c = proj(ground_shadow((t.x, t.y, t.h)))
        rx = t.r * SCALE * 1.05
        ry = t.r * SCALE * math.sin(ELEV) * 1.05
        sd.ellipse([c[0] - rx, c[1] - ry, c[0] + rx, c[1] + ry], fill=255)
    sh = sh.filter(ImageFilter.GaussianBlur(SCALE * 0.6))
    shadow_rgba = Image.new('RGBA', (Wp, Hp), (18, 22, 40, 0))
    shadow_rgba.putalpha(sh.point(lambda v: int(v * 0.42)))
    img.alpha_composite(shadow_rgba)

    # objek urut depth (jauh dulu)
    items = [(o.depth(), 'o', o) for o in objs] + [(t.depth() - 0.5, 't', t) for t in trees]
    items.sort(key=lambda it: -it[0])
    d = ImageDraw.Draw(img)
    for _, kind, it in items:
        if kind == 'o':
            d = draw_obj(img, d, it)
        else:
            draw_tree(img, it)
            d = ImageDraw.Draw(img)

    # grading: hangat siang Banjarmasin + vignette lembut
    arr = np.array(img).astype(np.float32)
    yy, xx = np.mgrid[0:Hp, 0:Wp]
    vx = (xx / Wp - 0.5) * 1.4
    vy = (yy / Hp - 0.5) * 1.6
    vig = 1.0 - 0.22 * np.clip(vx * vx + vy * vy, 0, 1.5)
    arr[:, :, :3] *= vig[:, :, None]
    arr[:, :, 0] *= 1.03
    arr[:, :, 2] *= 0.97
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    del arr, yy, xx, vig
    img = img.convert('RGB')
    if SS > 1:
        img = img.resize((W, H), Image.LANCZOS)
    img = img.filter(ImageFilter.UnsharpMask(radius=1.2, percent=40, threshold=2))
    img.save(out, optimize=True)
    if anchors_out:
        data = {k: [round(v, 4) for v in to_norm(p)] for k, p in anchors.items()}
        with open(anchors_out, 'w') as f:
            json.dump({'size': [width, height], 'anchors': data}, f, indent=2)
    return anchors


if __name__ == '__main__':
    out = sys.argv[1]
    w = int(sys.argv[2]); h = int(sys.argv[3])
    ss = int(sys.argv[4]) if len(sys.argv) > 4 else 2
    anc = sys.argv[5] if len(sys.argv) > 5 else None
    fh = float(sys.argv[6]) if len(sys.argv) > 6 else 118.0
    render(out, w, h, ss, anc, focus_h=fh)
