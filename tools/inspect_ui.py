from PIL import Image
import os, sys
root = r"D:\Game\Godot\Game\zhenyaota\assets\ui"
for f in sorted(os.listdir(root)):
    if not f.endswith('.png'):
        continue
    im = Image.open(os.path.join(root, f)).convert('RGBA')
    print(f, im.size, 'bbox', im.getbbox())

# locate orb centers in bb_orb_plate: analyze bright pixels clusters
im = Image.open(os.path.join(root, 'bb_orb_plate_3x.png')).convert('RGBA')
w, h = im.size
px = im.load()
# orange orb: high R, mid G
import statistics
ox = oy = n = 0
pxs = []
for y in range(h):
    for x in range(w):
        r, g, b, a = px[x, y]
        if a > 200 and r > 150 and 60 < g < 140 and b < 90:
            pxs.append((x, y))
if pxs:
    print('orange bbox', min(p[0] for p in pxs), min(p[1] for p in pxs), max(p[0] for p in pxs), max(p[1] for p in pxs))
# purple orb: r ~ 90-140, g<70, b 70-120
pxs = []
for y in range(h):
    for x in range(w):
        r, g, b, a = px[x, y]
        if a > 200 and 80 < r < 150 and g < 80 and 60 < b < 130 and r > b:
            pxs.append((x, y))
if pxs:
    print('purple bbox', min(p[0] for p in pxs), min(p[1] for p in pxs), max(p[0] for p in pxs), max(p[1] for p in pxs))