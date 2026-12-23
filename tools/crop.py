from PIL import Image
import sys
# usage: crop.py src out x y w h [scale]
src, out, x, y, w, h = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:7])
s = float(sys.argv[7]) if len(sys.argv) > 7 else 1
im = Image.open(src).crop((x, y, x + w, y + h))
if s != 1:
    im = im.resize((int(w * s), int(h * s)), Image.NEAREST)
im.save(out)
print(out, im.size)