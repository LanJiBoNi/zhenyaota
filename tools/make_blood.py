"""赤炼血猿：抠深灰底 → 裁切 → 缩放到目标高 → 48 色量化 + 硬 alpha → 输出"""
import sys
from collections import deque
from PIL import Image, ImageFilter

src = sys.argv[1]
out = sys.argv[2]
TARGET_H = int(sys.argv[3]) if len(sys.argv) > 3 else 252
SCALE = 3

im = Image.open(src).convert("RGBA")
w, h = im.size
px = im.load()

# 背景色：取四角均值
corners = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))
TOL = 26

def close_to_bg(c):
    return abs(c[0] - bg[0]) <= TOL and abs(c[1] - bg[1]) <= TOL and abs(c[2] - bg[2]) <= TOL

# 从边界泛洪，去掉背景
seen = [[False] * w for _ in range(h)]
q = deque()
for x in range(w):
    for y in (0, h - 1):
        if close_to_bg(px[x, y]):
            q.append((x, y))
            seen[y][x] = True
for y in range(h):
    for x in (0, w - 1):
        if close_to_bg(px[x, y]) and not seen[y][x]:
            q.append((x, y))
            seen[y][x] = True
while q:
    x, y = q.popleft()
    px[x, y] = (0, 0, 0, 0)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and close_to_bg(px[nx, ny]):
            seen[ny][nx] = True
            q.append((nx, ny))

bbox = im.getbbox()
im = im.crop(bbox)
w, h = im.size
nw = max(1, round(w * TARGET_H / h))
im = im.resize((nw, TARGET_H), Image.LANCZOS)

# 48 色量化（含 alpha 一起量化后再硬边）
rgba = im.convert("RGBA")
q48 = rgba.convert("RGB").quantize(colors=48, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
out_im = Image.new("RGBA", q48.size)
a = im.getchannel("A")
# 形态学开运算：先腐蚀再膨胀，去掉背景残留的碎点
a = a.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
q48_p = q48.load()
a_p = a.load()
o = out_im.load()
for y in range(q48.size[1]):
    for x in range(q48.size[0]):
        al = a_p[x, y]
        al = 255 if al >= 120 else 0
        if al == 0:
            o[x, y] = (0, 0, 0, 0)
        else:
            c = q48_p[x, y]
            o[x, y] = (c[0], c[1], c[2], 255)

out_im = out_im.resize((out_im.size[0] * SCALE, out_im.size[1] * SCALE), Image.NEAREST)
out_im.save(out)
print(out, out_im.size)
