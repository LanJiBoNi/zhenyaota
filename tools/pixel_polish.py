## 像素后处理：按 codixel 的工艺规则 polishing 已量化的美术像素
## 1) 色阶做色相偏移：暗部偏冷（蓝）、亮部偏暖（黄），避免"灰糊"
## 2) 平涂色带之间只打 1px 有序抖动（Bayer 4x4），不做全图 dither
## 3) 可选 sel-out 描边：在最外轮廓内描一圈暗色，保证在深色背景上读得出剪影
import colorsys
from PIL import Image

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def _shift_palette(colors, hue_amount=0.055, sat_gain=1.0):
    out = {}
    for c in colors:
        r, g, b = c
        h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
        if s > 0.08:
            # 亮部往暖（+h 偏黄），暗部往冷（-h 偏蓝）
            h = (h + (l - 0.5) * 2.0 * hue_amount) % 1.0
            s = min(1.0, s * sat_gain)
        nr, ng, nb = colorsys.hls_to_rgb(h, l, s)
        out[c] = (int(nr * 255), int(ng * 255), int(nb * 255))
    return out


def _bayer(x, y):
    return (BAYER4[y % 4][x % 4] + 0.5) / 16.0


def polish(im: Image.Image, hue_amount=0.055, dither=True, sat_gain=1.02) -> Image.Image:
    rgb = im.convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    mapping = _shift_palette(set(px[x, y] for x in range(w) for y in range(h)), hue_amount, sat_gain)
    shifted = Image.new("RGB", (w, h))
    sp = shifted.load()
    for y in range(h):
        for x in range(w):
            sp[x, y] = mapping[px[x, y]]
    if dither:
        src = shifted.copy().load()
        for y in range(h):
            for x in range(w):
                base = src[x, y]
                for dx, dy in ((1, 0), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx >= w or ny >= h:
                        continue
                    nb = src[nx, ny]
                    if nb == base:
                        continue
                    # 交界处按有序阈值掺入邻色，形成 1px 抖动带
                    if _bayer(x, y) < 0.5:
                        shifted.putpixel((x, y), nb)
                    break
    out = shifted.convert("RGBA")
    out.putalpha(im.split()[-1])
    return out


def sel_out(im: Image.Image, color=(26, 18, 14)) -> Image.Image:
    """在最外一圈不透明像素的内侧描暗边（像素画常用 sel-out）"""
    a = im.split()[-1]
    w, h = im.size
    ap = a.load()
    rgb = im.convert("RGB")
    rp = rgb.load()
    out = im.copy()
    for y in range(h):
        for x in range(w):
            if ap[x, y] < 128:
                continue
            edge = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= w or ny >= h or ap[nx, ny] < 128:
                    edge = True
                    break
            if edge:
                r, g, b = rp[x, y]
                # 只在自身已经偏暗的区域描边，避免把白袍描脏
                if (r + g + b) / 3.0 < 210:
                    out.putpixel((x, y), (color[0], color[1], color[2], ap[x, y]))
    return out
