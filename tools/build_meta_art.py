## 道基界面美术：丹田大作（384 美术像素 ×2 = 768）+ 六个分支徽记（88 ×2 = 176）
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
    # 丹田大作改铜金线描，192 会吃掉细线，改用 384 美术像素 ×2 = 768
    ("meta_dantian_src", "meta_dantian", 384, False, 2),
    # 六枚支脉徽记改线描风，用 88 美术像素 ×2 = 176（线描靠解析度）
    ("meta_gengu_src", "meta_ic_gengu", 88, True, 2),
    ("meta_lingtai_src", "meta_ic_lingtai", 88, True, 2),
    ("meta_nangzhong_src", "meta_ic_nangzhong", 88, True, 2),
    ("meta_cangjing_src", "meta_ic_cangjing", 88, True, 2),
    ("meta_bingxia_src", "meta_ic_bingxia", 88, True, 2),
    ("meta_fayuan_src", "meta_ic_fayuan", 88, True, 2),
]


def build(src_name: str, dst_name: str, art_h: int, key_black: bool, scale: int = SCALE) -> None:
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


if __name__ == "__main__":
    for job in JOBS:
        build(*job)
