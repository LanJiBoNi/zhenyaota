## 道基界面美术：丹田大作（384 美术像素 ×2 = 768）+ 十八枚节点彩图标（88 ×2 = 176）
## 图标黑底抠掉、内容裁到 bbox、补正方形，并清掉暗部辉光噪点
import os
import sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(PROJ, "tools"))

import pixel_art as P
import pixel_polish as Q
from PIL import Image

SRC = os.path.join(PROJ, "tools", "_art_src")
OUT = os.path.join(PROJ, "assets", "ui")

NODE_ICONS = [
    "gengu1", "gengu2", "gengu3",
    "lingtai1", "lingtai2", "lingtai3",
    "nangzhong1", "nangzhong2", "nangzhong3",
    "cangjing1", "cangjing2", "cangjing3",
    "bingxia1", "bingxia2", "bingxia3",
    "fayuan1", "fayuan2", "fayuan3",
]


def build(src_name: str, dst_name: str, art_h: int, key_black: bool, scale: int = 4) -> None:
    src = os.path.join(SRC, src_name + ".png")
    if not os.path.exists(src):
        print("缺源图 " + src_name)
        return
    im = P.load_rgba(src)
    small = P.pixelize(im, art_h)
    small = Q.polish(small, hue_amount=0.03, dither=False, sat_gain=1.0)
    if key_black:
        px = small.load()
        for y in range(small.height):
            for x in range(small.width):
                r, g, b, a = px[x, y]
                if int(r) + int(g) + int(b) < 26:
                    px[x, y] = (0, 0, 0, 0)
        small = small.convert("RGBA")
    big = small.resize((small.width * scale, small.height * scale), Image.NEAREST)
    big.save(os.path.join(OUT, dst_name + ".png"))
    print("%-16s art %dx%d -> %dx%d" % (dst_name, small.width, small.height, big.width, big.height))


def _flood_key(im: Image.Image, tol: int = 45) -> None:
    """从四周边缘泛洪去背景：只吃掉与边角底色连通的暗部，保留物件自身的深色块。"""
    from collections import deque
    w, h = im.size
    px = im.load()
    ref = px[0, 0]
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if x < 0 or y < 0 or x >= w or y >= h or seen[i]:
            continue
        r, g, b, a = px[x, y]
        if abs(r - ref[0]) > tol or abs(g - ref[1]) > tol or abs(b - ref[2]) > tol:
            continue
        seen[i] = 1
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q.append((x + dx, y + dy))


def build_icon(key: str, art_h: int = 88, scale: int = 2, thresh: int = 26) -> None:
    src = os.path.join(SRC, "meta_%s_src.png" % key)
    if not os.path.exists(src):
        print("缺源图 meta_%s_src" % key)
        return
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    _flood_key(im, 45)
    bbox = im.getbbox()
    if bbox is None:
        print("空图 " + key)
        return
    m = int(min(w, h) * 0.015)
    im = im.crop((max(0, bbox[0] - m), max(0, bbox[1] - m), min(w, bbox[2] + m), min(h, bbox[3] + m)))
    side = max(im.width, im.height)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    small = P.pixelize(canvas, art_h)
    small = Q.polish(small, hue_amount=0.03, dither=False, sat_gain=1.02)
    sp = small.load()
    W, H = small.size
    for y in range(H):
        for x in range(W):
            r, g, b, a = sp[x, y]
            if int(r) + int(g) + int(b) <= thresh:
                sp[x, y] = (0, 0, 0, 0)
    # 小连通块若是暗部辉光残渣（平均亮度低）就清掉，保留高光碎屑与小星芒
    seen = [[False] * W for _ in range(H)]
    for y0 in range(H):
        for x0 in range(W):
            if seen[y0][x0] or sp[x0, y0][3] == 0:
                continue
            stack = [(x0, y0)]
            seen[y0][x0] = True
            comp = []
            while stack:
                cx, cy = stack.pop()
                comp.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < W and 0 <= ny < H and not seen[ny][nx] and sp[nx, ny][3] > 0:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            tot = 0
            for cx, cy in comp:
                r, g, b, a = sp[cx, cy]
                tot += int(r) + int(g) + int(b)
            mean = tot / float(len(comp))
            if len(comp) < 4 or (len(comp) < 60 and mean < 120):
                for cx, cy in comp:
                    sp[cx, cy] = (0, 0, 0, 0)
    small = small.convert("RGBA")
    # 重新裁到内容边界，留出内边距后补正方形，保证居中、不触边、不变形
    bb = small.getbbox()
    if bb:
        small = small.crop(bb)
    side = max(small.width, small.height)
    pad = int(side * 0.10)
    side2 = side + pad * 2
    canvas = Image.new("RGBA", (side2, side2), (0, 0, 0, 0))
    canvas.paste(small, ((side2 - small.width) // 2, (side2 - small.height) // 2))
    big = canvas.resize((art_h * scale, art_h * scale), Image.NEAREST)
    big.save(os.path.join(OUT, "meta_ic_%s.png" % key))
    print("%-16s art %dx%d -> %dx%d" % ("meta_ic_" + key, canvas.width, canvas.height, big.width, big.height))


if __name__ == "__main__":
    # 丹田大作 384 美术像素 ×2 = 768（保留黑底，融进夜色）
    build("meta_dantian_src", "meta_dantian", 384, False, 2)
    # 十八枚节点彩图标 88 美术像素 ×2 = 176
    for k in NODE_ICONS:
        build_icon(k)
