"""女剑修立绘 + 标题主视觉：下载 AI 图 -> 抠白底 -> 256x384×3 像素化(48色) -> 写入 assets
用法: python tools/make_female.py
"""
from PIL import Image
import os, collections, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, 'assets')
TOOLS = os.path.join(ROOT, 'tools')


def fetch(url, name):
    p = os.path.join(TOOLS, name)
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req, timeout=90) as r, open(p, 'wb') as f:
        f.write(r.read())
    return p


def cover(im, tw, th):
    w, h = im.size
    if w / h > tw / th:
        nw = int(h * tw / th)
        im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = int(w * th / tw)
        im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    return im


def pixelize(im, lw, lh, colors=48):
    im = im.convert('RGB')
    small = im.resize((lw, lh), Image.BOX)
    q = small.quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.NONE)
    return q.convert('RGB')


def up3(im):
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


def cut_white(im, tol=24):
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
        if r >= 255 - tol and g >= 255 - tol and b >= 255 - tol:
            seen[y * w + x] = 1
            px[x, y] = (255, 255, 255, 0)
            dq.append((x + 1, y)); dq.append((x - 1, y)); dq.append((x, y + 1)); dq.append((x, y - 1))
    return im


def trim_alpha(im):
    bb = im.getchannel('A').getbbox()
    return im.crop(bb) if bb else im


def char_sprite(src, dst, lw=256, lh=384):
    """抠白底 → 等比缩到 lw×lh 内 → 底部对齐 → 48 色 + 硬 alpha → ×3"""
    im = trim_alpha(cut_white(Image.open(src)))
    sc = min(lw / im.width, lh / im.height)
    tw = max(1, int(round(im.width * sc)))
    th = max(1, int(round(im.height * sc)))
    sm = im.resize((tw, th), Image.BOX)
    rgb = sm.convert('RGB').quantize(colors=48, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    al = sm.getchannel('A').point(lambda v: 255 if v > 100 else 0)
    body = rgb.convert('RGBA')
    body.putalpha(al)
    canvas = Image.new('RGBA', (lw, lh), (0, 0, 0, 0))
    canvas.paste(body, ((lw - tw) // 2, lh - th))
    out3 = up3(canvas)
    out3.save(dst)
    print(dst, out3.size)


def main():
    # 1) 女剑修战斗/奖励/结算立绘
    p = fetch('https://aka.doubaocdn.com/s/i6uVEU11ft', '_gen_nv.png')
    char_sprite(p, os.path.join(A, 'chars', 'hero_nv.png'))
    # 2) 标题主视觉（女剑修背影）640x360 逻辑 / 48 色 / x3
    p2 = fetch('https://aka.doubaocdn.com/s/2q4M4N5cB5', '_gen_title_nv.png')
    im = cover(Image.open(p2).convert('RGB'), 16, 9)
    up3(pixelize(im, 640, 360, 48)).save(os.path.join(A, 'bg', 'title_bg.png'))
    print('title_bg ok')


if __name__ == '__main__':
    main()
