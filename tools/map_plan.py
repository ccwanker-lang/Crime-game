"""Top-down map from the headless dump (map revision, user 2026-12-23). No Godot window needed.

    python tools/map_plan.py [dump.json] [out.png] [--scale=2] [--crop=x0,z0,x1,z1] [--labels]

Reads screenshots/map_dump.json (made by `-- --map-dump`, headless) and draws every footprint coloured by kind:
ground / fields / paving / water / roads / greenery / buildings by height (low = tan, mid = orange, high = blue) /
props, the traffic routes (thin yellow), properties (red dots) and a 50 m grid with coordinates.
+X = right, +Z = down (as seen from above with north = -Z up).
"""
import json
import sys

from PIL import Image, ImageDraw, ImageFont

args = [a for a in sys.argv[1:] if not a.startswith("--")]
opts = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[1:] if a.startswith("--"))
dump = args[0] if args else "screenshots/map_dump.json"
out = args[1] if len(args) > 1 else "screenshots/map_top.png"
S = float(opts.get("scale", "2"))
X0, Z0, X1, Z1 = [float(v) for v in opts.get("crop", "-215,-460,250,420").split(",")]
labels = "labels" in opts

d = json.load(open(dump, encoding="utf-8"))
W, H = int((X1 - X0) * S), int((Z1 - Z0) * S)
img = Image.new("RGB", (W, H), (205, 214, 190))
dr = ImageDraw.Draw(img, "RGBA")
try:
    font = ImageFont.truetype("arial.ttf", max(10, int(5 * S)))
    small = ImageFont.truetype("arial.ttf", max(8, int(3.5 * S)))
except Exception:
    font = small = ImageFont.load_default()


def px(x, z):
    return ((x - X0) * S, (z - Z0) * S)


def rect(it, fill, outline=None):
    a = px(it["x0"], it["z0"])
    b = px(it["x1"], it["z1"])
    dr.rectangle([a, b], fill=fill, outline=outline)


# Border mountains: everything outside gen_border.py's LAND rects (drawn as grey hatch).
import re
_src = open("tools/generators/gen_border.py", encoding="utf-8").read()
_land = _src[_src.index("LAND = ["):_src.index("]", _src.index("LAND = ["))]
LAND = [tuple(float(v) for v in m) for m in re.findall(r"\(([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+)\)", _land)]
mask = Image.new("L", (W, H), 255)
md = ImageDraw.Draw(mask)
for x0, z0, x1, z1 in LAND:
    md.rectangle([px(x0, z0), px(x1, z1)], fill=0)
hatch = Image.new("RGB", (W, H), (150, 150, 155))
hd = ImageDraw.Draw(hatch)
for i in range(-H, W, int(6 * S)):
    hd.line([(i, 0), (i + H, H)], fill=(120, 120, 128), width=1)

ORDER = ["ground", "field", "paved", "water", "road", "green", "prop", "building", "tower"]
items = sorted(d["items"], key=lambda i: ORDER.index(i["k"]) if i["k"] in ORDER else 99)
for it in items:
    k = it["k"]
    w, h = it["x1"] - it["x0"], it["z1"] - it["z0"]
    if k == "mountain":
        continue
    if k == "ground":
        rect(it, (150, 185, 110, 255))
    elif k == "field":
        rect(it, (200, 190, 110, 255))
    elif k == "paved":
        rect(it, (190, 190, 185, 255))
    elif k == "water":
        rect(it, (90, 140, 200, 255))
    elif k == "road":
        rect(it, (85, 85, 90, 255))
    elif k == "green":
        if w * h > 900:
            rect(it, (60, 120, 60, 90))  # backdrop / tree rows: translucent
        else:
            a, b = px(it["x0"], it["z0"]), px(it["x1"], it["z1"])
            dr.ellipse([a, b], fill=(40, 105, 45, 220))
    elif k == "prop":
        if w * h < 0.5:
            continue
        rect(it, (120, 115, 110, 200))
    elif k in ("building", "tower"):
        top = it["y1"]
        if k == "tower" or top > 22:
            col = (60, 90, 160, 255)
        elif top > 10:
            col = (205, 130, 60, 255)
        else:
            col = (165, 110, 80, 255)
        rect(it, col, (40, 30, 25, 255))
        if labels and w * h > 60:
            dr.text(px(it["x0"] + 0.5, it["z0"] + 0.5), "%d" % round(top), fill=(255, 255, 255), font=small)
img.paste(hatch, (0, 0), mask)
dr = ImageDraw.Draw(img, "RGBA")
for r in d["routes"]:
    pts = [px(p[0], p[1]) for p in r]
    if len(pts) > 1:
        dr.line(pts + [pts[0]], fill=(255, 220, 40, 200), width=max(1, int(S / 2)))
for p in d["properties"]:
    x, y = px(p["x"], p["z"])
    dr.ellipse([x - 2 * S, y - 2 * S, x + 2 * S, y + 2 * S], fill=(230, 30, 30))
    dr.text((x + 3 * S, y - 2 * S), p["n"], fill=(140, 0, 0), font=small)
# 50 m grid with coordinates.
g = 50
x = (int(X0) // g) * g
while x <= X1:
    a = px(x, Z0)[0]
    dr.line([(a, 0), (a, H)], fill=(0, 0, 0, 40 if x % 100 else 90), width=1)
    dr.text((a + 2, 2), "x%d" % x, fill=(0, 0, 0), font=small)
    x += g
z = (int(Z0) // g) * g
while z <= Z1:
    b = px(X0, z)[1]
    dr.line([(0, b), (W, b)], fill=(0, 0, 0, 40 if z % 100 else 90), width=1)
    dr.text((2, b + 2), "z%d" % z, fill=(0, 0, 0), font=small)
    z += g
img.save(out)
print("[map_plan] %s (%dx%d px, %.1f px/m)" % (out, W, H, S))
