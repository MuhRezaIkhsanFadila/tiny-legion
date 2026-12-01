"""Gedung arena battle, gaya fasad flat tampak depan (acuan: arena_east lama).

Satu bahasa visual untuk keempat sisi: dinding krem, pilar cokelat muda,
atap genteng terakota dengan list gelap, jendela biru berbingkai terang,
papan nama biru, pohon bulat, semak, dan bayangan elips.

python3 arena_facades.py OUTDIR
Ukuran kanvas sama dengan kotak arena di scripts/arena_campuses.gd.
"""
import sys

from PIL import Image, ImageDraw, ImageFilter

SS = 2  # supersampling

WALL = (229, 216, 191)
WALL_SHADE = (214, 199, 171)
PILLAR = (184, 165, 139)
WIN = (39, 106, 136)
WIN_EDGE = (217, 233, 231)
GLASS_EDGE = (185, 226, 231)
ROOF = (195, 94, 53)
ROOF_DARK = (168, 78, 44)
ROOF_LIGHT = (214, 112, 66)
EAVE = (75, 81, 88)
SIGN = (36, 102, 167)
SIGN_EDGE = (234, 244, 255)
TREE_D = (46, 116, 61)
TREE_M = (79, 169, 84)
TREE_M2 = (77, 154, 72)
TREE_L = (120, 200, 91)
TRUNK = (118, 80, 57)
WIN_LIGHT = (62, 134, 163)
WIN_DARK = (30, 88, 115)
SILL = (240, 232, 214)
ROOF_LINE = (178, 84, 47)
EAVE_SHADOW = (60, 50, 40, 70)

TARGETS = {
    'north': (1800, 637),
    'east': (800, 1166),
    'south': (2100, 459),
    'west': (800, 1166),
}


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new('RGBA', (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    @staticmethod
    def _s(v):
        return [round(c * SS) for c in v]

    def rect(self, x0, y0, x1, y1, fill, outline=None, width=0):
        self.d.rectangle(self._s((x0, y0, x1 - 1, y1 - 1)), fill=fill,
                         outline=outline, width=round(width * SS) if outline else 0)

    def poly(self, pts, fill):
        self.d.polygon([(round(x * SS), round(y * SS)) for x, y in pts], fill=fill)

    def circle(self, cx, cy, r, fill):
        self.d.ellipse(self._s((cx - r, cy - r, cx + r, cy + r)), fill=fill)

    def ellipse(self, cx, cy, rx, ry, fill):
        self.d.ellipse(self._s((cx - rx, cy - ry, cx + rx, cy + ry)), fill=fill)

    def shadow(self, x0, x1, ground, ry):
        m = Image.new('L', self.img.size, 0)
        ImageDraw.Draw(m).ellipse(self._s((x0, ground - ry, x1, ground + ry)), fill=255)
        m = m.filter(ImageFilter.GaussianBlur(6 * SS))
        layer = Image.new('RGBA', self.img.size, (8, 12, 28, 0))
        layer.putalpha(m.point(lambda v: int(v * 0.55)))
        self.img.alpha_composite(layer)
        self.d = ImageDraw.Draw(self.img)

    def shade(self, x0, y0, x1, y1):
        layer = Image.new('RGBA', self.img.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).rectangle(self._s((x0, y0, x1, y1)), fill=EAVE_SHADOW)
        self.img.alpha_composite(layer)
        self.d = ImageDraw.Draw(self.img)

    def save(self, path):
        self.img.resize((self.w, self.h), Image.LANCZOS).save(path, optimize=True)


# ---------- komponen ----------

def window(c, x0, y0, x1, y1):
    c.rect(x0, y0, x1, y1, WIN, WIN_EDGE, 3)
    w, h = x1 - x0, y1 - y0
    c.poly([(x0 + 4, y1 - 4), (x0 + w * 0.32, y0 + 4), (x0 + w * 0.48, y0 + 4),
            (x0 + w * 0.16, y1 - 4)], WIN_LIGHT)
    c.rect(x0 + 3, y0 + 3, x1 - 3, y0 + 3 + h * 0.14, WIN_DARK)
    c.rect(x0 - 5, y1, x1 + 5, y1 + 6, SILL)


def hip_roof(c, x0, x1, base, h, overhang, eave=True):
    """Atap perisai tampak depan: trapesium, ujung samping lebih gelap."""
    bx0, bx1 = x0 - overhang, x1 + overhang
    inset = min(h * 1.1, (bx1 - bx0) / 2 - 8)
    tx0, tx1 = bx0 + inset, bx1 - inset
    top = base - h
    c.poly([(bx0, base), (bx1, base), (tx1, top), (tx0, top)], ROOF)
    c.poly([(bx0, base), (tx0, top), (tx0 + h * 0.35, base)], ROOF_DARK)
    c.poly([(bx1, base), (tx1, top), (tx1 - h * 0.35, base)], ROOF_DARK)
    rows = max(3, int(h / 22))
    for k in range(1, rows):
        y = top + h * k / rows
        f = (y - top) / h
        lx = tx0 + (bx0 - tx0) * f + h * 0.35 * f
        rx = tx1 + (bx1 - tx1) * f - h * 0.35 * f
        if rx - lx > 10:
            c.rect(lx, y - 1.5, rx, y + 1.5, ROOF_LINE)
    c.rect(tx0, top, tx1, top + 6, ROOF_LIGHT)
    if eave:
        c.rect(x0 - overhang * 0.6, base, x1 + overhang * 0.6, base + 16, EAVE)
        c.shade(x0, base + 16, x1, base + 40)


def gable(c, cx, base, half_w, h):
    c.poly([(cx - half_w, base), (cx + half_w, base), (cx, base - h)], ROOF)
    c.poly([(cx, base - h), (cx + half_w, base), (cx + half_w * 0.55, base)], ROOF_DARK)
    rows = max(3, int(h / 22))
    for k in range(1, rows):
        f = k / rows
        y = base - h + h * f
        c.rect(cx - half_w * f, y - 1.5, cx + half_w * 0.55 * f, y + 1.5, ROOF_LINE)


def wing(c, x0, x1, ground, floors, floor_h, cols, roof_h, overhang=34,
         skip=None, parapet=18, win_ratio=(0.62, 0.46)):
    """Blok kelas: dinding, pilar antar-bay, jendela, atap perisai."""
    top = ground - floors * floor_h - parapet
    c.rect(x0, top, x1, ground, WALL)
    bay = (x1 - x0) / cols
    pw = max(14, bay * 0.12)
    for i in range(cols + 1):
        px = x0 + i * bay
        c.rect(px - pw / 2 if i else x0, top, px + pw / 2 if i < cols else x1, ground, PILLAR)
    for f in range(1, floors):
        c.rect(x0, ground - f * floor_h - 3, x1, ground - f * floor_h + 3, PILLAR)
    ww, wh = bay * win_ratio[0], floor_h * win_ratio[1]
    for f in range(floors):
        fy = ground - (f + 1) * floor_h + (floor_h - wh) * 0.42
        for i in range(cols):
            if skip and (f, i) in skip:
                continue
            cx = x0 + (i + 0.5) * bay
            window(c, cx - ww / 2, fy, cx + ww / 2, fy + wh)
    c.rect(x0 - 6, ground - 12, x1 + 6, ground, PILLAR)
    if roof_h:
        hip_roof(c, x0, x1, top, roof_h, overhang)
    return top


def glass_curtain(c, x0, y0, x1, y1, cols, rows):
    c.rect(x0, y0, x1, y1, WIN)
    gw, gh = (x1 - x0) / cols, (y1 - y0) / rows
    for r in range(rows):
        for k in range(cols):
            gx, gy = x0 + k * gw, y0 + r * gh
            window(c, gx + 10, gy + 8, gx + gw - 10, gy + gh - 8)


def sign(c, x0, y0, x1, y1):
    c.rect(x0 - 4, y0 - 4, x1 + 4, y1 + 4, SIGN_EDGE)
    c.rect(x0, y0, x1, y1, SIGN)


def entrance(c, cx, ground, w, h, mullions=2):
    c.rect(cx - w / 2, ground - h, cx + w / 2, ground, EAVE)
    f = max(14, w * 0.09)
    c.rect(cx - w / 2 + f, ground - h + f, cx + w / 2 - f, ground, WIN)
    gx0, gy0 = cx - w / 2 + f, ground - h + f
    c.poly([(gx0 + 6, ground), (gx0 + w * 0.3, gy0), (gx0 + w * 0.42, gy0), (gx0 + w * 0.18, ground)], WIN_LIGHT)
    for i in range(1, mullions + 1):
        mx = cx - w / 2 + i * w / (mullions + 1)
        c.rect(mx - 9, ground - h + f, mx + 9, ground, PILLAR)


def tree(c, x, ground, r):
    c.rect(x - r * 0.17, ground - r * 1.5, x + r * 0.17, ground, TRUNK)
    cy = ground - r * 2.05
    c.circle(x - r * 0.05, cy + r * 0.05, r * 0.95, TREE_D)
    c.circle(x - r * 0.45, cy + r * 0.3, r * 0.75, TREE_M)
    c.circle(x + r * 0.4, cy - r * 0.05, r * 0.75, TREE_M)
    c.ellipse(x - r * 0.5, cy - r * 0.05, r * 0.42, r * 0.3, TREE_L)
    c.ellipse(x + r * 0.42, cy - r * 0.32, r * 0.3, r * 0.3, TREE_L)


def shrubs(c, x0, x1, ground, r, step):
    x = x0
    k = 0
    while x <= x1:
        rr = r * (1.0 if k % 2 == 0 else 0.8)
        c.circle(x, ground - rr * 0.6, rr, TREE_M2 if k % 3 else TREE_M)
        c.circle(x - rr * 0.3, ground - rr * 0.9, rr * 0.35, TREE_L)
        x += step
        k += 1


# ---------- empat gedung ----------

def build_north():
    # Rektorat: menara tengah berkaca + dua sayap kelas beratap perisai.
    W, H = TARGETS['north']
    c = Canvas(W, H)
    g = 598
    c.shadow(70, W - 70, g + 4, 22)
    wing(c, 190, 730, g, 2, 128, 4, 100)
    wing(c, 1070, 1610, g, 2, 128, 4, 100)
    # menara tengah
    tx0, tx1 = 700, 1100
    top = g - 3 * 128 - 30
    gable(c, 900, top + 40, 300, 170)
    c.rect(tx0, top, tx1, g, WALL)
    c.rect(tx0, top, tx0 + 26, g, PILLAR)
    c.rect(tx1 - 26, top, tx1, g, PILLAR)
    glass_curtain(c, 780, top + 30, 1020, g - 200, 2, 2)
    sign(c, 760, g - 188, 1040, g - 150)
    entrance(c, 900, g, 210, 128)
    c.rect(tx0 - 6, g - 12, tx1 + 6, g, PILLAR)
    shrubs(c, 230, 1570, g + 6, 15, 85)
    tree(c, 150, g + 4, 62)
    tree(c, 1650, g + 4, 62)
    return c


def build_east():
    # Gedung kuliah bertingkat: kolom kaca tengah, atap pelana, pintu utama.
    W, H = TARGETS['east']
    c = Canvas(W, H)
    g = 1040
    c.shadow(70, W - 70, g + 10, 26)
    floors, fh = 6, 112
    body_top = g - floors * fh - 20
    # atap pelana di belakang massa tengah
    gable(c, 400, body_top + 10, 300, 210)
    c.rect(130, body_top - 6, 670, body_top + 14, EAVE)
    # sayap kiri & kanan (satu kolom jendela per sisi)
    for x0, x1 in ((110, 285), (515, 690)):
        c.rect(x0, body_top + 14, x1, g, WALL)
        c.rect(x0, body_top + 14, x0 + 22, g, PILLAR)
        c.rect(x1 - 22, body_top + 14, x1, g, PILLAR)
        for f in range(floors):
            fy = g - (f + 1) * fh + 26
            if f == 0:
                continue
            window(c, x0 + 38, fy, x1 - 38, fy + 54)
    # massa tengah lebih tinggi
    mt = body_top - 70
    c.rect(270, mt, 530, g, WALL)
    c.rect(270, mt, 292, g, PILLAR)
    c.rect(508, mt, 530, g, PILLAR)
    glass_curtain(c, 310, mt + 50, 490, g - 290, 2, 5)
    sign(c, 290, g - 270, 510, g - 228)
    entrance(c, 400, g, 200, 200)
    c.rect(104, g - 14, 696, g, PILLAR)
    shrubs(c, 130, 670, g + 12, 17, 60)
    tree(c, 110, g + 8, 70)
    tree(c, 690, g + 8, 70)
    return c


def build_south():
    # Blok kelas panjang dua lantai: dua bentang atap perisai + selasar.
    W, H = TARGETS['south']
    c = Canvas(W, H)
    g = 428
    c.shadow(60, W - 60, g + 4, 18)
    fh = 92
    top = g - 2 * fh - 14
    skip = {(0, 5), (0, 6)}
    wing(c, 130, 1050, g, 2, fh, 12, 0, skip=skip, parapet=14)
    wing(c, 1050, 1970, g, 2, fh, 12, 0, skip={(0, 5), (0, 6)}, parapet=14)
    hip_roof(c, 130, 1970, top, 150, 40, eave=False)
    c.rect(1047, top - 150, 1053, top, ROOF_DARK)  # sambungan dua bentang
    c.rect(100, top, 2000, top + 16, EAVE)
    for cx in (590, 1510):
        entrance(c, cx, g, 130, 76, mullions=1)
        sign(c, cx - 80, g - 98, cx + 80, g - 82)
    shrubs(c, 160, 1940, g + 6, 13, 70)
    for x in (340, 820, 1280, 1760):
        tree(c, x, g + 4, 44)
    return c


def build_west():
    # Perpustakaan: blok bertingkat beratap perisai, menara jam, serambi berpilar.
    W, H = TARGETS['west']
    c = Canvas(W, H)
    g = 1040
    c.shadow(70, W - 70, g + 10, 26)
    floors, fh = 6, 100
    skip = {(0, 1), (0, 2), (1, 1), (1, 2)}
    top = wing(c, 100, 700, g, floors, fh, 4, 0, skip=skip, parapet=24,
               win_ratio=(0.6, 0.5))
    hip_roof(c, 100, 700, top, 165, 40)
    # menara jam di bubungan
    c.rect(345, top - 300, 455, top - 120, WALL)
    c.rect(345, top - 300, 360, top - 120, PILLAR)
    c.rect(440, top - 300, 455, top - 120, PILLAR)
    c.circle(400, top - 243, 30, SIGN_EDGE)
    c.circle(400, top - 243, 24, SIGN)
    hip_roof(c, 345, 455, top - 300, 70, 18, eave=False)
    # serambi berpilar dengan pediment
    pt = g - 190
    entrance(c, 400, g, 180, 170)
    gable(c, 400, pt, 175, 55)
    sign(c, 232, pt, 568, pt + 30)
    for px in (245, 320, 480, 555):
        c.rect(px - 14, pt + 34, px + 14, g, PILLAR)
        c.rect(px - 10, pt + 34, px + 10, g, WALL)
        c.rect(px + 4, pt + 34, px + 12, g, WALL_SHADE)
    c.rect(94, g - 14, 706, g, PILLAR)
    shrubs(c, 130, 670, g + 12, 17, 60)
    tree(c, 100, g + 8, 70)
    tree(c, 700, g + 8, 70)
    return c


BUILDERS = {'north': build_north, 'east': build_east, 'south': build_south, 'west': build_west}

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    for side, fn in BUILDERS.items():
        path = f"{out}/arena_{side}.png"
        fn().save(path)
        print(path)
