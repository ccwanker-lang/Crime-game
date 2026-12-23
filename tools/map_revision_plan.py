"""Draws the map revision plan (user 2026-12-23) over the current top-down map -> docs/map_plan.png.

    python tools/map_revision_plan.py

Base = docs/map_before_top.png's source (screenshots/map_dump.json via tools/map_plan.py, same crop + scale).
Overlay: new / changed roads (yellow), zone outlines with their new use, removed things (red X).
"""
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

S = 1.6
X0, Z0, X1, Z1 = -215, -160, 160, 450
subprocess.run([sys.executable, "tools/map_plan.py", "screenshots/map_dump.json", "screenshots/_plan_base.png",
                "--scale=%g" % S, "--crop=%d,%d,%d,%d" % (X0, Z0, X1, Z1)], check=True)
img = Image.open("screenshots/_plan_base.png").convert("RGB")
# Fade the base so the plan reads on top.
img = Image.blend(img, Image.new("RGB", img.size, (255, 255, 255)), 0.45)
dr = ImageDraw.Draw(img, "RGBA")
try:
    f = ImageFont.truetype("arialbd.ttf", 13)
    fs = ImageFont.truetype("arial.ttf", 11)
except Exception:
    f = fs = ImageFont.load_default()


def p(x, z):
    return ((x - X0) * S, (z - Z0) * S)


def zone(x0, z0, x1, z1, colour, label, sub=""):
    dr.rectangle([p(x0, z0), p(x1, z1)], fill=colour + (70,), outline=colour + (255,), width=2)
    x, y = p(x0, z0)
    dr.text((x + 4, y + 3), label, fill=(20, 20, 20), font=f)
    if sub:
        dr.text((x + 4, y + 18), sub, fill=(40, 40, 40), font=fs)


def road(pts, colour=(240, 190, 0)):
    dr.line([p(*q) for q in pts], fill=colour + (255,), width=6)


def cross(x, z):
    a, b = p(x - 8, z - 8), p(x + 8, z + 8)
    dr.line([a, b], fill=(220, 30, 30, 255), width=4)
    dr.line([(a[0], b[1]), (b[0], a[1])], fill=(220, 30, 30, 255), width=4)


# Height steps (village -> row houses -> apartments -> core) in the old city grid.
zone(-48, 106, 100, 138, (200, 140, 90), "A  Southgate: row houses", "back to back with Garden Row, fronts on z 144")
zone(-48, 150, 0, 198, (200, 140, 90), "B  row houses + corner shops", "2-3 floors")
zone(72, 150, 96, 198, (200, 140, 90), "B", "")
zone(12, 150, 60, 198, (230, 170, 60), "C  apartments", "4-6 fl., shops below")
zone(-48, 210, 0, 258, (230, 170, 60), "C", "")
zone(72, 210, 96, 258, (230, 170, 60), "C", "")
zone(12, 270, 60, 318, (230, 170, 60), "C", "+ building site")
zone(12, 210, 60, 258, (70, 100, 180), "D  core", "7-10 floors")
zone(-48, 270, 0, 318, (60, 150, 60), "E  city park", "")
zone(72, 270, 96, 318, (140, 140, 140), "F  car park", "")
zone(108, 106, 140, 318, (200, 140, 90), "G  ribbon", "semis + small blocks")
zone(108, -138, 140, 98, (200, 140, 90), "H  Eastside ribbon", "houses along the highway")
zone(-72, 330, 140, 440, (150, 90, 170), "I  Bayview (rich)", "villas, pools, gates, hedges")
# Roads: new links + the villa lanes.
road([(-66, 84), (-66, 144), (-54, 144)])           # coast link
road([(30, 84), (30, 144)])                          # Market Street
road([(-54, 324), (-54, 396), (102, 396), (102, 324)])  # Bayview loop
road([(6, 324), (6, 396)])                           # Bay Avenue (tree-lined)
for x, z in [(-36, 360), (6, 352), (40, 362), (78, 352), (118, 362)]:
    cross(x, z)                                      # the stray skyline towers go
dr.text(p(-212, 430), "Plan 2026-12-23: yellow = new roads, red X = removed towers. Ring: village - highway x 102 - "
        "city - Bayview - coast road x -54/-66 - Garden Row.", fill=(0, 0, 0), font=fs)
img.save("docs/map_plan.png")
print("[plan] docs/map_plan.png", img.size)
