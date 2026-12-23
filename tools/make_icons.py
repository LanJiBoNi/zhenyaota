"""生成新图标：下载 AI 像素图标 -> 去深色底 -> 24x24 量化(32 色) -> assets/icons
用法: python tools/make_icons.py
"""
from PIL import Image, ImageFilter, ImageEnhance
import os, urllib.request, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, 'tools')
ICONS = os.path.join(ROOT, 'assets', 'icons')

SRC = [
    ('https://aka.doubaocdn.com/s/Tthq2NXryM', 'ic_r_sword', 52, 20),
    ('https://aka.doubaocdn.com/s/Hsq52cApgB', 'ic_r_mirror', 52, 20),
    ('https://aka.doubaocdn.com/s/vdvvvAgesm', 'ic_r_orb', 52, 20),
    ('https://aka.doubaocdn.com/s/aQA83VVzh7', 'ic_r_pill', 52, 20),
    ('https://aka.doubaocdn.com/s/Gt2NaUVVWj', 'ic_r_bead', 52, 20),
    ('https://aka.doubaocdn.com/s/RgPQOGAxCN', 'ic_r_pot', 52, 20),
    ('https://aka.doubaocdn.com/s/m4Rz4U1YLL', 'ic_forge', 70, 30),
    ('https://aka.doubaocdn.com/s/s7LYUkwT5F', 'ic_card', 52, 20),
    ('https://aka.doubaocdn.com/s/IvG3FdeuPr', 'ic_cleanse', 82, 60),
    # 地图节点图标（28px 逻辑）
    ('https://aka.doubaocdn.com/s/SxdDsyYFA1', 'ic_n_battle', 52, 20),
    ('https://aka.doubaocdn.com/s/lJNU2npTU7', 'ic_n_elite', 52, 20),
    ('https://aka.doubaocdn.com/s/ln4GL2TuTa', 'ic_n_event', 112, 95),
    ('https://aka.doubaocdn.com/s/Hp4navLZ9I', 'ic_n_shop', 52, 20),
    ('https://aka.doubaocdn.com/s/9HOZoXqITh', 'ic_n_rest', 60, 30),
    ('https://aka.doubaocdn.com/s/bNjU3UQSno', 'ic_n_chest', 52, 20),
    ('https://aka.doubaocdn.com/s/9S8sMS7CQR', 'ic_n_boss', 52, 20),
]
SIZE = 24


def fetch(url, name):
    p = os.path.join(TOOLS, name + '.png')
    if not os.path.exists(p):
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req, timeout=60) as r, open(p, 'wb') as f:
            f.write(r.read())
    return p


def cut_bg(im, lum_th=52, sat_th=20):
    """从四边泛洪，把深色中性背景抠成透明"""
    im = im.convert('RGBA')
    w, h = im.size
    px = im.load()
    seen = bytearray(w * h)
    dq = collections.deque()
    for x in range(w):
        dq.append((x, 0)); dq.append((x, h - 1))
    for y in range(h):
        dq.append((0, y)); dq.append((w - 1, y))
    while dq:
        x, y = dq.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or seen[y * w + x]:
            continue
        r, g, b, a = px[x, y]
        mx = max(r, g, b)
        mn = min(r, g, b)
        if mx <= lum_th and (mx - mn) <= sat_th:
            seen[y * w + x] = 1
            px[x, y] = (r, g, b, 0)
            dq.append((x + 1, y)); dq.append((x - 1, y)); dq.append((x, y + 1)); dq.append((x, y - 1))
    return im


def process(url, name, lum=52, sat=20, size=SIZE):
    p = fetch(url, '_' + name)
    im = Image.open(p).convert('RGB')
    if name == 'ic_forge':
        im = ImageEnhance.Brightness(im).enhance(1.35)
        im = ImageEnhance.Contrast(im).enhance(1.12)
    # 缩到 96 后抠图，再降到逻辑像素尺寸，减少噪点
    im96 = im.resize((96, 96), Image.BOX)
    cut = cut_bg(im96, lum, sat)
    bb = cut.getchannel('A').getbbox()
    if bb:
        # 方形裁切并留 3% 边距
        cx = (bb[0] + bb[2]) // 2
        cy = (bb[1] + bb[3]) // 2
        half = max(bb[2] - bb[0], bb[3] - bb[1]) // 2 + 2
        half = min(half, 48)
        box = (max(0, cx - half), max(0, cy - half), min(96, cx + half), min(96, cy + half))
        cut = cut.crop(box).resize((size, size), Image.BOX)
    else:
        cut = cut.resize((size, size), Image.BOX)
    rgb = cut.convert('RGB').quantize(colors=32, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    al = cut.getchannel('A').point(lambda v: 255 if v > 128 else 0)
    out = rgb.convert('RGBA')
    out.putalpha(al)
    out.save(os.path.join(ICONS, name + '.png'))
    return out


def main():
    outs = []
    for url, name, lum, sat in SRC:
        sz = 28 if name.startswith('ic_n_') else SIZE
        outs.append((name, process(url, name, lum, sat, sz)))
    # 校验联络表 x6
    sheet = Image.new('RGBA', (len(outs) * 150, 160), (34, 23, 19, 255))
    for i, (name, im) in enumerate(outs):
        big = im.resize((144, 144), Image.NEAREST)
        sheet.paste(big, (i * 150 + 3, 8), big)
    sheet.save(os.path.join(TOOLS, '_icons_new.png'))
    print('ok', [n for n, _ in outs])


if __name__ == '__main__':
    main()