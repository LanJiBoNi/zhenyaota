## 道基界面美术：丹田大作（192 美术像素 ×4 = 768）+ 六个分支徽记（44 ×4 = 176）
## 徽记黑底抠掉，丹田保留黑底（直接融进夜色背景）
import os
import sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(PROJ, "tools"))

import pixel_art as P
import pixel_polish as Q
from PIL import Image

SRC = os.path.join(PROJ, "tools", "_art_src")
OUT = os.path.join(PROJ, "assets", "ui")
SCALE = 4

JOBS = [
    ("meta_dantian_src", "meta_dantian", 192, False),
    ("meta_gengu_src", "meta_ic_gengu", 44, True),
    ("meta_lingtai_src", "meta_ic_lingtai", 44, True),
    ("meta_nangzhong_src", "meta_ic_nangzhong", 44, True),
    ("meta_cangjing_src", "meta_ic_cangjing", 44, True),
    ("meta_bingxia_src", "meta_ic_bingxia", 44, True),
    ("meta_fayuan_src", "meta_ic_fayuan", 44, True),
]


def build(src_name: str, dst_name: str, art_h: int, key_black: bool) -> None:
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
    big = small.resize((small.width * SCALE, small.height * SCALE), Image.NEAREST)
    big.save(os.path.join(OUT, dst_name + ".png"))
    print("%-16s art %dx%d -> %dx%d" % (dst_name, small.width, small.height, big.width, big.height))


if __name__ == "__main__":
    for s, d, h, k in JOBS:
        build(s, d, h, k)
