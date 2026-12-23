"""Concept sketch of a new, compact map (user 2026-12-23: analysis first, nothing is built from this yet).

    python tools/map_concept.py            -> docs/map_concept.png + sizes and route lengths on stdout

World units = metres, x = east, y = south (up in the picture = north). Pure drawing: no game data is read or changed.
"""
import heapq
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.interpolate import splev, splprep
from scipy.ndimage import distance_transform_edt, gaussian_filter

S, W, H = 2.6, 690, 500
rnd = random.Random(7)
OX, OY = 20, 10


def px(p):
    return ((p[0] + OX) * S, (p[1] + OY) * S)


def spline(pts, closed=False, step=3.0):
    pts = list(pts) + ([pts[0]] if closed else [])
    a = np.array(pts, float)
    tck, _ = splprep([a[:, 0], a[:, 1]], s=0, per=closed, k=min(3, len(a) - 1))
    n = max(8, int(sum(math.dist(p, q) for p, q in zip(pts, pts[1:])) * 1.1 / step))
    x, y = splev(np.linspace(0, 1, n), tck)
    return list(zip(x, y))


LAND = spline([(60, 110), (150, 48), (280, 32), (420, 34), (545, 62), (604, 150), (612, 250), (598, 345), (565, 408),
               (510, 432), (462, 412), (430, 380), (375, 368), (325, 374), (270, 372), (215, 398), (130, 404),
               (62, 382), (40, 300), (42, 200)], True)
RIVER = spline([(290, 116), (300, 135), (308, 160), (318, 200), (330, 245), (326, 300), (316, 345), (318, 385)])
ROADS = {
    "ring": (spline([(100, 305), (72, 262), (84, 205), (130, 172), (180, 186), (232, 176), (285, 192), (335, 196), (395, 180), (455, 192), (515, 196), (558, 228), (576, 280),
                     (560, 335), (505, 366), (440, 350), (385, 342), (318, 344), (255, 346), (185, 332)], True), 9),
    "main": (spline([(74, 262), (130, 272), (190, 284), (250, 280), (328, 278), (400, 284), (480, 272), (577, 284)]), 9),
    "old town": (spline([(215, 178), (222, 215), (238, 245), (236, 282), (246, 315), (255, 346)]), 7),
    "city avenue": (spline([(398, 180), (398, 235), (402, 284), (398, 315), (390, 342)]), 9),
    "city east": (spline([(455, 192), (452, 235), (456, 275), (452, 315), (446, 351)]), 7),
    "city cross": (spline([(347, 232), (372, 240), (398, 236), (452, 236), (505, 244), (562, 235)]), 7),
    "riverside": (spline([(338, 196), (348, 230), (350, 262), (344, 282), (338, 312), (337, 344)]), 6),
    "eastside": (spline([(480, 272), (488, 300), (520, 314), (570, 306)]), 6),
    "slum lane": (spline([(152, 178), (165, 210), (195, 228), (228, 222)]), 5),
    "harbour": (spline([(100, 305), (85, 345), (120, 376), (175, 372), (185, 332)]), 7),
    "bay lane": (spline([(560, 335), (570, 378), (535, 408), (492, 400), (478, 362)]), 6),
    "pass": (spline([(100, 188), (66, 158), (92, 128), (142, 140), (150, 112), (108, 96), (140, 72), (205, 100), (270, 88), (330, 100),
                     (420, 124), (500, 120), (566, 150), (556, 190), (558, 228)]), 7),
    "bunker track": (spline([(235, 97), (246, 118), (238, 138)]), 4),
}
ZONES = [  # name, colour, polygon, label spot
    ("1 Prison", (214, 120, 110), [(152, 52), (232, 40), (238, 88), (160, 90)], (195, 66)),
    ("2 Army base + short airstrip", (150, 160, 105), [(300, 40), (505, 42), (512, 106), (420, 112), (306, 88)], (405, 74)),
    ("3 Slums", (205, 150, 120), [(150, 184), (212, 186), (228, 234), (170, 242)], (188, 208)),
    ("4 Farm", (214, 200, 110), [(82, 200), (138, 180), (160, 226), (162, 268), (86, 256)], (118, 236)),
    ("5 Docks", (150, 165, 180), [(70, 312), (180, 338), (186, 396), (74, 382)], (128, 356)),
    ("6 Old town (centre)", (232, 180, 120), [(170, 244), (308, 200), (312, 338), (192, 326)], (250, 262)),
    ("7 City", (140, 160, 205), [(342, 196), (470, 196), (468, 344), (336, 338)], (402, 262)),
    ("10 Rosehill (suburb)", (190, 205, 150), [(470, 204), (545, 214), (572, 270), (474, 266)], (518, 256)),
    ("12 Eastside", (225, 200, 150), [(474, 282), (574, 290), (560, 330), (505, 358), (474, 350)], (525, 328)),
    ("13 Harbour quarter", (190, 175, 165), [(84, 272), (166, 286), (184, 328), (110, 306)], (140, 306)),
    ("11 Bayview (villas)", (225, 190, 205), [(474, 366), (560, 340), (596, 345), (560, 406), (505, 428), (462, 402)], (530, 385)),
]
DENS = {"3": (24, 6), "4": (4, 11), "5": (9, 15), "6": (62, 9), "7": (46, 14), "10": (24, 9), "11": (11, 13), "12": (18, 9), "13": (9, 11), "1": (6, 14), "2": (11, 13)}


def inside(p, poly):
    c = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > p[1]) != (y2 > p[1]) and p[0] < (x2 - x1) * (p[1] - y1) / (y2 - y1) + x1:
            c = not c
    return c


def area(poly):
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1]))) / 2


IW, IH = int(W * S), int(H * S)
mask = Image.new("L", (IW, IH), 0)
ImageDraw.Draw(mask).polygon([px(p) for p in LAND], fill=255)
land = np.array(mask) > 0
yy, xx = np.mgrid[0:IH, 0:IW]
mx, my = xx / S - OX, yy / S - OY
# height: border mountains round the north / west / east, a ridge between the valley and the prison plateau
coast_y = 372 + 0 * mx
out = distance_transform_edt(~land) / S
h = np.where(land, 0, np.clip(out * 1.6, 0, 95)) * (my < 330 + 40 * (mx > 560))
for x0, y0, r, a in [(95, 150, 30, 26), (165, 145, 30, 42), (225, 142, 30, 50), (285, 138, 28, 36), (355, 150, 32, 46), (430, 156, 30, 36), (500, 158, 28, 28)]:
    h = h + a * np.exp(-(((mx - x0) / (r * 1.5)) ** 2 + ((my - y0) / (r * .72)) ** 2))
h = gaussian_filter(h, 7)
noise = gaussian_filter(np.random.default_rng(3).normal(size=h.shape), 9)
h = h * (1 + 0.5 * noise)
sea = ~land & (my > 330 + 40 * (mx > 560)) | ~land & (h < 1.5) & (my > 300)
gy, gx = np.gradient(gaussian_filter(h, 2))
shade = np.clip(1 + (gx * 1.0 + gy * 1.0) * 1.1, .62, 1.3)[..., None]
grass, rock, snow = np.array([160, 192, 122.]), np.array([128, 128, 122.]), np.array([238, 242, 246.])
t1, t2 = np.clip((h - 9) / 20, 0, 1)[..., None], np.clip((h - 40) / 18, 0, 1)[..., None]
rgb = ((grass * (1 - t1) + rock * t1) * (1 - t2) + snow * t2) * shade
dsea = distance_transform_edt(sea)[..., None] / S
water = np.array([120, 185, 215.]) * (1 - np.clip(dsea / 60, 0, 1)) + np.array([62, 120, 175.]) * np.clip(dsea / 60, 0, 1)
beach = land & (distance_transform_edt(~sea) / S < 9) & (mx > 335) & (mx < 470)
rgb = np.where(sea[..., None], water, rgb)
rgb = np.where(beach[..., None], np.array([236, 220, 165.]), rgb)
img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).filter(ImageFilter.SMOOTH)
dr = ImageDraw.Draw(img, "RGBA")
for name, col, poly, _ in ZONES:
    dr.polygon([px(p) for p in poly], fill=col + (95,), outline=col + (230,))
for i in range(6):
    dr.line([px((92 + i * 8, 212 + i)), px((100 + i * 9, 248))], fill=(170, 140, 60, 200), width=5)
# park, square, football pitch, airstrip, quay, jetty
dr.polygon([px(p) for p in [(270, 296), (308, 292), (304, 334), (268, 334)]], fill=(90, 160, 80, 230))
dr.rectangle([px((340, 296)), px((372, 332))], fill=(90, 160, 80, 230))
dr.rectangle([px((338, 52)), px((498, 62))], fill=(95, 95, 100, 255))
dr.line([px((345, 57)), px((492, 57))], fill=(255, 255, 255, 220), width=2)
dr.rectangle([px((80, 384)), px((190, 399))], fill=(170, 170, 165, 255))
for q in ((100, 397), (150, 397), (520, 428)):
    dr.rectangle([px(q), px((q[0] + 7, q[1] + 24))], fill=(150, 125, 95, 255))
dr.ellipse([px((276, 104)), px((304, 124))], fill=(95, 160, 205, 255))
for g in ((178, 300), (562, 262), (292, 84)):
    dr.rectangle([px((g[0] - 6, g[1] - 5)), px((g[0] + 6, g[1] + 5))], fill=(230, 60, 60, 255), outline=(255, 255, 255, 255), width=2)
dr.line([px(p) for p in RIVER], fill=(95, 160, 205, 255), width=int(13 * S), joint="curve")
for name, (pts, w) in ROADS.items():
    dr.line([px(p) for p in pts], fill=(60, 60, 66, 255), width=int((w + 2) * S), joint="curve")
for name, (pts, w) in ROADS.items():
    dr.line([px(p) for p in pts], fill=(250, 205, 70, 255) if name == "ring" else (225, 225, 225, 255), width=3)
allroad = [(p, w) for pts, w in ROADS.values() for p in pts]
placed, count = [], {}
for name, col, poly, _ in ZONES:
    key = name.split()[0]
    n, size = DENS[key]
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    tries = 0
    while count.get(key, 0) < n and tries < 9000:
        tries += 1
        p = (rnd.uniform(min(xs), max(xs)), rnd.uniform(min(ys), max(ys)))
        s = size * rnd.uniform(.8, 1.15)
        if not inside(p, poly) or any(math.dist(p, q) < (s + r) * .56 for q, r in placed):
            continue
        dmin, near = min((math.dist(p, q) - w / 2, q) for q, w in allroad)
        lim = 60 if key in "124" else 22 if key == "5" else 17 + s * .5
        if dmin < s * .62 + 1.5 or dmin > lim or min(math.dist(p, q) for q in RIVER) < 8 + s * .7:
            continue
        if 266 < p[0] < 310 and 290 < p[1] < 336 or 336 < p[0] < 376 and 292 < p[1] < 334 or key == "2" and p[1] < 70:
            continue
        a = math.atan2(near[1] - p[1], near[0] - p[0])
        c = [px((p[0] + s / 2 * (u * math.cos(a) - v * math.sin(a)), p[1] + s / 2 * (u * math.sin(a) + v * math.cos(a)))) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        dr.polygon(c, fill={"7": (92, 115, 175, 255), "11": (240, 236, 228, 255)}.get(key, (188, 98, 68, 255)), outline=(50, 40, 40, 255))
        placed.append((p, s))
        count[key] = count.get(key, 0) + 1
dr.rectangle([px((227, 132)), px((250, 146))], fill=(40, 40, 45, 255))


def font(n):
    try:
        return ImageFont.truetype("arialbd.ttf", n)
    except OSError:
        return ImageFont.load_default()


def text(p, s, n=22, fill=(20, 20, 25)):
    dr.text(px(p), s, font=font(n), fill=fill, anchor="mm", stroke_width=4, stroke_fill=(255, 255, 255, 235))


for name, _, _, at in ZONES:
    text(at, name)
text((238, 156), "8 Bunker (hidden)", 20)
text((330, 14), "9 Snowy border mountains", 24)
text((288, 314), "Park", 17)
text((400, 366), "Beach boulevard", 18)
text((318, 402), "River mouth + bridge", 18)
text((322, 180), "North bridge", 16)
text((330, 292), "Main bridge", 16)
text((90, 146), "Mountain pass", 18)
text((330, 455), "SEA", 34, (25, 70, 120))
text((548, 136), "East descent", 18)
text((90, 474), "yellow = ring road, red = gas station", 20)
dr.rectangle([px((500, 466)), px((600, 470))], fill=(20, 20, 25, 255))
text((550, 478), "100 m", 18)
text((640, 30), "N", 30)
dr.polygon([px((640, 0)), px((634, 16)), px((646, 16))], fill=(20, 20, 25, 255))
img.save("docs/map_concept.png")

print("land %.3f km2" % (area(LAND) / 1e6), "buildings", count, sum(count.values()))
xs, ys = [p[0] for p in LAND], [p[1] for p in LAND]
print("extent %.0f x %.0f m" % (max(xs) - min(xs), max(ys) - min(ys)))
length = {k: sum(math.dist(a, b) for a, b in zip(v[0], v[0][1:])) for k, v in ROADS.items()}
print("roads m", {k: round(v) for k, v in length.items()}, round(sum(length.values())))
nodes = [p for v in ROADS.values() for p in v[0]]
adj = {i: [] for i in range(len(nodes))}
i = 0
for v in ROADS.values():
    for k in range(len(v[0]) - 1):
        d = math.dist(nodes[i + k], nodes[i + k + 1])
        adj[i + k].append((i + k + 1, d)); adj[i + k + 1].append((i + k, d))
    i += len(v[0])
for a in range(len(nodes)):
    for b in range(a + 1, len(nodes)):
        d = math.dist(nodes[a], nodes[b])
        if d < 6:
            adj[a].append((b, d)); adj[b].append((a, d))
P = {"prison": (190, 95), "army": (400, 119), "bunker": (238, 138), "farm": (74, 240), "docks": (120, 376), "slums": (195, 228),
     "centre": (236, 282), "city": (402, 284), "rosehill": (551, 228), "bayview": (535, 408)}


def dist(a, b):
    s = min(range(len(nodes)), key=lambda k: math.dist(nodes[k], P[a]))
    e = min(range(len(nodes)), key=lambda k: math.dist(nodes[k], P[b]))
    D, q = {s: 0}, [(0, s)]
    while q:
        c, u = heapq.heappop(q)
        if u == e:
            return c
        for v, w in adj[u]:
            if c + w < D.get(v, 1e9):
                D[v] = c + w
                heapq.heappush(q, (c + w, v))
    return None


for a, b in [("centre", "slums"), ("centre", "farm"), ("centre", "docks"), ("centre", "city"), ("city", "bayview"), ("city", "rosehill"),
             ("docks", "bayview"), ("docks", "city"), ("centre", "bunker"), ("centre", "prison"), ("prison", "army"), ("army", "rosehill"), ("bayview", "army")]:
    d = dist(a, b)
    print(a, b, "NO ROUTE" if d is None else "%.0f m, walk %.0f s, sprint %.0f s, car %.0f s" % (d, d / 4.2, d / 6.8, d / 11))
worst = max(((dist(a, b) or 0, a, b) for a in P for b in P if a < b))
print("longest", worst)
