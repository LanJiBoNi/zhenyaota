## 重建怪物立绘：4× 像素网格（普通 105 美术像素、塔主 115），与主角同网格
## 夜月逆光处理：色相偏移 + 略微降饱和，让怪在幽蓝夜景里不"贴纸"
import os
import sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(PROJ, "tools"))

import pixel_art as P
import pixel_polish as Q
from PIL import Image

SCALE = 4
JOBS = [
    ("liechi", "emy_liechi_px", 105),
    ("funang", "emy_funang_px", 105),
    ("kuiyan", "emy_kuiyan_px", 105),
    ("kumian", "emy_kumian_px", 105),
    ("shimo", "emy_shimo_px", 105),
    ("boss_frost", "boss_frost_px", 115),
    ("boss_blood", "boss_blood_px", 115),
]


def build(src_name: str, dst_name: str, art_h: int) -> None:
    src = os.path.join(PROJ, "tools", "_art_src", src_name + ".png")
    if not os.path.exists(src):
        print("缺源图: " + src_name)
        return
    im = P.load_rgba(src)
    if not P.has_alpha(im):
        im = P.strip_flat_bg(im)
    small = P.pixelize(im, art_h)
    small = Q.polish(small, hue_amount=0.04, dither=False, sat_gain=0.94)
    big = small.resize((small.width * SCALE, small.height * SCALE), Image.NEAREST)
    dst = os.path.join(PROJ, "assets", "enemies", dst_name + ".png")
    big.save(dst)
    print("%-16s art %dx%d -> %dx%d" % (dst_name, small.width, small.height, big.width, big.height))


if __name__ == "__main__":
    for s, d, h in JOBS:
        build(s, d, h)
