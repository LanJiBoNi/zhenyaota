## 重建六主角立绘：288 美术像素 ×4 = 768×1152（与引擎内立绘区 1:1 对齐）
## 用法：python tools/build_heroes.py
import os
import sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(PROJ, "tools"))

import pixel_art as P
import pixel_polish as Q
from PIL import Image

ART_H = 288
SCALE = 4
CANVAS = (768, 1152)

# 源图（tools/_art_src） → 输出（assets/chars）
JOBS = [
    ("xueyi", "hero_nv_px"),
    ("qingfeng", "hero_battle_px"),
    ("mingzhu", "hero_fa_px"),
    ("zhuyin", "hero_hun_px"),
    ("zhubai", "hero_qi_px"),
    ("qingnang", "hero_dan_px"),
]


def build(src_name: str, dst_name: str) -> None:
    src = os.path.join(PROJ, "tools", "_art_src", src_name + ".png")
    base = P.load_rgba(src)
    if not P.has_alpha(base):
        base = P.strip_flat_bg(base)
    small = P.pixelize(base, ART_H)
    # 角色立绘：只做色相偏移（暗部偏冷/亮部偏暖），不做全图抖动，避免白衣起噪
    small = Q.polish(small, hue_amount=0.055, dither=False, sat_gain=1.03)
    big = small.resize((small.width * SCALE, small.height * SCALE), Image.NEAREST)
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(big, ((CANVAS[0] - big.width) // 2, CANVAS[1] - big.height), big)
    dst = os.path.join(PROJ, "assets", "chars", dst_name + ".png")
    canvas.save(dst)
    print("%-16s art %dx%d -> %s" % (dst_name, small.width, small.height, os.path.basename(dst)))


if __name__ == "__main__":
    for s, d in JOBS:
        build(s, d)
