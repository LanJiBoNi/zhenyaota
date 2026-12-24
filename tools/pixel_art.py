## 镇妖塔统一像素管线
## 口径：1 美术像素 = 3 屏幕像素；所有立绘按「逻辑美术高度」重采样 → 限定色板 → 硬 alpha → NEAREST x3
## 用法：
##   python tools/pixel_art.py hero   assets/chars/_src_hero_nv.png  assets/chars/hero_nv.png  384
##   python tools/pixel_art.py enemy  assets/enemies/_src_liechi.png assets/enemies/emy_liechi.png 140
##   python tools/pixel_art.py card   assets/cards/_src_slash.png    assets/cards/art_slash.png  30
import os
import sys
from PIL import Image, ImageChops

SCALE = 3
COLORS = 48


def load_rgba(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im


def has_alpha(im: Image.Image) -> bool:
    a = im.split()[-1]
    lo, hi = a.getextrema()
    return lo < 250


def strip_flat_bg(im: Image.Image, tol: int = 26) -> Image.Image:
    """无 alpha 时，从四角泛洪去掉接近纯白的背景"""
    from collections import deque
    w, h = im.size
    px = im.load()
    seed = []
    for x in range(w):
        seed.append((x, 0))
        seed.append((x, h - 1))
    for y in range(h):
        seed.append((0, y))
        seed.append((w - 1, y))
    ref = px[0, 0]
    if not (ref[0] > 235 and ref[1] > 235 and ref[2] > 235):
        return im
    seen = bytearray(w * h)
    q = deque()
    for p in seed:
        q.append(p)
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h:
            continue
        i = y * w + x
        if seen[i]:
            continue
        r, g, b, a = px[x, y]
        if abs(r - ref[0]) > tol or abs(g - ref[1]) > tol or abs(b - ref[2]) > tol:
            continue
        seen[i] = 1
        px[x, y] = (r, g, b, 0)
        q.append((x + 1, y))
        q.append((x - 1, y))
        q.append((x, y + 1))
        q.append((x, y - 1))
    return im


def trim(im: Image.Image) -> Image.Image:
    bb = im.split()[-1].getbbox()
    if bb:
        im = im.crop(bb)
    return im


def pixelize(im: Image.Image, art_h: int, colors: int = COLORS) -> Image.Image:
    im = trim(im)
    w, h = im.size
    art_w = max(1, int(round(w * art_h / float(h))))
    small = im.resize((art_w, art_h), Image.LANCZOS)
    # 硬 alpha：半透明边缘直接切掉，避免像素边缘发糊
    a = small.split()[-1].point(lambda v: 255 if v >= 128 else 0)
    rgb = small.convert("RGB").quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    out = Image.new("RGBA", (art_w, art_h))
    out.paste(rgb, (0, 0))
    out.putalpha(a)
    return out


def upscale(im: Image.Image, scale: int = SCALE) -> Image.Image:
    return im.resize((im.size[0] * scale, im.size[1] * scale), Image.NEAREST)


def run(kind: str, src: str, dst: str, art_h: int, scale: int = SCALE) -> None:
    im = load_rgba(src)
    if not has_alpha(im):
        im = strip_flat_bg(im)
        print("  [bg] 已去除纯白底")
    small = pixelize(im, art_h)
    big = upscale(small, scale)
    bak = os.path.join(os.path.dirname(dst), "_src_" + os.path.basename(dst))
    if not os.path.exists(bak):
        Image.open(src).save(bak)
    big.save(dst)
    print("%-6s %s -> %dx%d (art %dx%d x%d, %d 色)"
          % (kind, os.path.basename(dst), big.size[0], big.size[1], small.size[0], small.size[1], scale, COLORS))


if __name__ == "__main__":
    if len(sys.argv) < 5:
        print("usage: pixel_art.py <kind> <src> <dst> <art_h>")
        sys.exit(1)
    run(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]) if len(sys.argv) > 5 else SCALE)
