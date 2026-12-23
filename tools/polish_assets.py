"""P0/P1 美术打磨：下载 AI 生成图 -> 像素化(640x360/48色/×3) -> 写入 assets
用法: python tools/polish_assets.py
"""
from PIL import Image
import os, collections, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, 'assets')
TOOLS = os.path.join(ROOT, 'tools')


def fetch(url, name):
    p = os.path.join(TOOLS, name)
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req, timeout=60) as r, open(p, 'wb') as f:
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


def cut_white(im, tol=26):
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


def main():
    # 1) 标题主视觉：整图 640x360 逻辑 / 48 色 / x3
    p = fetch('https://aka.doubaocdn.com/s/9kMLIPPCDO', '_gen_title.png')
    im = cover(Image.open(p).convert('RGB'), 16, 9)
    up3(pixelize(im, 640, 360, 48)).save(os.path.join(A, 'bg', 'title_bg.png'))
    print('title_bg ok')

    # 2) 奇遇头图：截取 1200x360 横带，48 色
    p = fetch('https://aka.doubaocdn.com/s/B1NlN6UOdM', '_gen_event.png')
    im = cover(Image.open(p).convert('RGB'), 16, 9)
    big = up3(pixelize(im, 640, 360, 48))
    band = big.crop((360, 324, 1560, 684))  # 1200 x 360
    band.save(os.path.join(A, 'ui', 'event_head.png'))
    print('event_head ok', band.size)

    # 3) 宝箱：白底抠出 -> 高 294px(逻辑98x3) -> 48 色 + 硬 alpha
    p = fetch('https://aka.doubaocdn.com/s/nwLPbAUdVP', '_gen_chest.png')
    im = trim_alpha(cut_white(Image.open(p)))
    th = 98  # 逻辑像素高
    tw = max(1, round(im.width * th / im.height))
    sm = im.resize((tw, th), Image.BOX)
    # 量化 RGB，保留 alpha 阈值
    rgb = sm.convert('RGB').quantize(colors=48, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    al = sm.getchannel('A').point(lambda v: 255 if v > 110 else 0)
    out = rgb.convert('RGBA')
    out.putalpha(al)
    out3 = out.resize((out.width * 3, out.height * 3), Image.NEAREST)
    out3.save(os.path.join(A, 'ui', 'chest_sprite.png'))
    print('chest_sprite ok', out3.size)


if __name__ == '__main__':
    main()