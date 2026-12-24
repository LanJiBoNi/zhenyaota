## 卡面像素化：216×135 屏幕像素 = 72×45 美术像素 ×3（与放大后的卡框原生对齐）
## 场景类卡面允许用交界抖动（与白衣立绘不同），色相偏移统一冷暖
import os
import sys

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(PROJ, "tools"))

import pixel_art as P
import pixel_polish as Q
from PIL import Image

SRC = os.path.join(PROJ, "assets", "cards")
ART_H = 45
SCALE = 3


def build(name: str) -> None:
    src = os.path.join(SRC, name + ".png")
    if not os.path.exists(src):
        return
    im = P.load_rgba(src)
    small = P.pixelize(im, ART_H)
    small = Q.polish(small, hue_amount=0.05, dither=True, sat_gain=1.06)
    big = small.resize((small.width * SCALE, small.height * SCALE), Image.NEAREST)
    big.save(os.path.join(SRC, name + "_px.png"))
    print("%-22s art %dx%d -> %dx%d" % (name, small.width, small.height, big.width, big.height))


if __name__ == "__main__":
    names = sorted(n[:-4] for n in os.listdir(SRC)
                   if n.lower().endswith(".png") and n.startswith("art_") and not n.endswith("_px.png"))
    for n in names:
        build(n)
    print("共 %d 张卡面" % len(names))
