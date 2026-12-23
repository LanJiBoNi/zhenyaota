## 卡面插画管线：AI 原图 -> 144x90 逻辑像素（48 色量化）
## 用法: python tools/make_cardarts.py
import os
from PIL import Image, ImageEnhance

SRC = os.path.join(os.path.dirname(__file__), "_cardart_src")
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "cards"))

MAP = {
    "slash": "a1_slash.png",
    "rain": "a2_rain.png",
    "charge": "a3_charge.png",
    "combo": "a4_combo.png",
    "guard": "a5_guard.png",
    "reflect": "a6_reflect.png",
    "thorn": "a7_thorn.png",
    "poison": "a8_poison.png",
    "burn": "a9_burn.png",
    "wuxing": "a10_wuxing.png",
    "meditate": "a11_meditate.png",
    "bladebox": "a12_bladebox.png",
}

TARGET = (144, 90)
COLORS = 48


def process(path: str, name: str) -> None:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    # 源图恰好 1.6:1，直接缩；非 1.6 则居中裁
    want = TARGET[0] / TARGET[1]
    if abs(w / h - want) > 0.01:
        if w / h > want:
            nw = int(h * want)
            im = im.crop(((w - nw) // 2, 0, (w + nw) // 2, h))
        else:
            nh = int(w / want)
            im = im.crop((0, (h - nh) // 2, w, (h + nh) // 2))
    im = im.resize(TARGET, Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.12)
    im = ImageEnhance.Contrast(im).enhance(1.06)
    q = im.quantize(colors=COLORS, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    out = os.path.join(OUT, "art_%s.png" % name)
    q.save(out)
    print("%s -> %s %s" % (name, out, q.size))


if __name__ == "__main__":
    for name, f in MAP.items():
        p = os.path.join(SRC, f)
        if not os.path.exists(p):
            print("MISS %s" % p)
            continue
        process(p, name)
