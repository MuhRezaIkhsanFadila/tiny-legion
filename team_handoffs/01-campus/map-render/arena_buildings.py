"""Gedung arena battle ala UNISKA: empat PNG transparan HD untuk ArenaCampuses.

python3 arena_buildings.py OUTDIR
Pakai renderer render_campus.py (folder yang sama).
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import render_campus as rc

# Rasio kotak arena di scripts/arena_campuses.gd (w x h pada 1280x720 arena penuh).
TARGETS = {
    'north': (1800, 637),    # 0.33w x 0.20h
    'south': (2100, 459),    # 0.36w x 0.14h
    'east': (800, 1166),     # 0.125w x 0.32h
    'west': (800, 1166),
}


def world_north(rng):
    objs, trees = [], []
    rc.campus_wing(objs, -40, 0, -7, 14, 's', rng, roof_col=rc.TERRA, along='x')
    rc.campus_wing(objs, 7, 0, 40, 14, 's', rng, roof_col=rc.TERRA2, along='x')
    rc.campus_wing(objs, -7, 1, 7, 16, 's', rng, storeys=3, roof_col=rc.TERRA3, along='x', accent=True)
    rc.portico(objs, 0, 1, 3.7 * 2 + 0.4)
    for x in (-34, -22, 22, 34):
        trees.append(rc.Tree(x, -3.5, 2.6, rng))
    return objs, trees


def world_south(rng):
    objs, trees = [], []
    rc.campus_wing(objs, -46, 0, 0, 13, 'both_y', rng, roof_col=rc.TERRA, along='x', accent=True)
    rc.campus_wing(objs, 0, 0, 46, 13, 'both_y', rng, roof_col=rc.TERRA2, along='x')
    for x in (-38, -14, 14, 38):
        trees.append(rc.Tree(x, -3.2, 2.4, rng))
    return objs, trees


def world_east(rng):
    objs, trees = [], []
    rc.mosque(objs, -8, -8, 8, 8, rng, minaret=(11.5, 6.0), west_windows=True)
    trees.append(rc.Tree(9.5, -10, 2.0, rng, palm=True))
    trees.append(rc.Tree(-13, 4, 2.2, rng, palm=True))
    return objs, trees


def world_west(rng):
    objs, trees = [], []
    rc.campus_wing(objs, -7, -22, 7, 0, 'e', rng, roof_col=rc.TERRA2, along='y')
    rc.campus_wing(objs, -7, 0, 7, 22, 'e', rng, roof_col=rc.TERRA, along='y')
    trees.append(rc.Tree(10, -18, 2.4, rng))
    trees.append(rc.Tree(10, 6, 2.2, rng))
    return objs, trees


CAMS = {
    # (elevasi, yaw): sudut kamera mengikuti titik hilang lantai arena.
    'north': (34.0, 0.0),
    'south': (58.0, 0.0),
    'west': (28.0, -24.0),
    'west': (40.0, -14.0),
}


def all_points(objs, trees):
    pts = []
    for o in objs:
        for f in o.faces:
            pts.extend(f[0])
    for t in trees:
        pts.append((t.x - t.r, t.y, t.h + t.r))
        pts.append((t.x + t.r, t.y, t.h - t.r))
        pts.append((t.x, t.y, 0))
    return pts


def render_one(side, outdir):
    rng = random.Random({'north': 3, 'south': 5, 'east': 7, 'west': 11}[side])
    builder = {'north': world_north, 'south': world_south, 'east': world_east, 'west': world_west}[side]
    objs, trees = builder(rng)
    elev, yaw = CAMS[side]
    tw, th = TARGETS[side]
    ss = 2
    rc.ELEV = math.radians(elev)
    rc.YAW = math.radians(yaw)
    rc.setup(tw, th, ss, 100.0, 0.0)
    rc.SCALE = 1.0
    rc.CX = rc.CY = 0.0
    pts = all_points(objs, trees) + [rc.ground_shadow(p) for p in all_points(objs, [])]
    sp = [rc.proj(p) for p in pts]
    xs = [p[0] for p in sp]; ys = [p[1] for p in sp]
    bw, bh = max(xs) - min(xs), max(ys) - min(ys)
    W, H = tw * ss, th * ss
    margin = 0.03
    scale = float(min(W * (1 - 2 * margin) / bw, H * (1 - 2 * margin) / bh))
    rc.SCALE = scale
    # rata bawah-tengah
    rc.CX = W / 2 - (min(xs) + max(xs)) / 2 * scale
    rc.CY = H * (1 - margin) - max(ys) * scale

    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    # bayangan kontak lembut (alpha saja)
    sh = Image.new('L', (W, H), 0)
    sd = ImageDraw.Draw(sh)
    for o in objs:
        gp = [rc.ground_shadow(p) for p in o.shadow_pts] + [(p[0], p[1], 0.0) for p in o.shadow_pts]
        hh = rc.hull([rc.proj(p) for p in gp])
        if len(hh) >= 3:
            sd.polygon(hh, fill=255)
    for t in trees:
        c = rc.proj(rc.ground_shadow((t.x, t.y, t.h)))
        rx = t.r * scale; ry = t.r * scale * math.sin(rc.ELEV)
        sd.ellipse([c[0] - rx, c[1] - ry, c[0] + rx, c[1] + ry], fill=255)
    sh = sh.filter(ImageFilter.GaussianBlur(scale * 0.7))
    shadow = Image.new('RGBA', (W, H), (8, 10, 24, 0))
    shadow.putalpha(sh.point(lambda v: int(v * 0.5)))
    img.alpha_composite(shadow)

    items = [(o.depth(), 'o', o) for o in objs] + [(t.depth() - 0.5, 't', t) for t in trees]
    items.sort(key=lambda it: -it[0])
    d = ImageDraw.Draw(img)
    for _, kind, it in items:
        if kind == 'o':
            d = rc.draw_obj(img, d, it)
        else:
            rc.draw_tree(img, it)
            d = ImageDraw.Draw(img)
    img = img.resize((tw, th), Image.LANCZOS)
    path = f"{outdir}/arena_{side}.png"
    img.save(path, optimize=True)
    return path


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    for s in ('north', 'east', 'south', 'west'):
        print(render_one(s, out))
