## 敌人立绘统一像素密度：统一到「1 美术像素 = 3 屏幕像素」，与主角同密度
## 逻辑高度：普通怪 140、塔主 153 -> 纹理 = 逻辑高 x3（420 / 459），战斗界面 1:1 绘制
import os, glob
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "assets", "enemies")
BAK = os.path.join(ROOT, "tools", "_enemy_bak")
BOSSES = {"boss_frost.png", "boss_blood.png"}
ART_H_NORMAL = 140
ART_H_BOSS = 153
COLORS = 48


def trim(im: Image.Image) -> Image.Image:
    bb = im.split()[-1].getbbox()
    if bb:
        im = im.crop(bb)
    return im


def process(name: str) -> None:
    p = os.path.join(SRC, name)
    im = Image.open(p).convert("RGBA")
    if not os.path.exists(os.path.join(BAK, name)):
        os.makedirs(BAK, exist_ok=True)
        im.save(os.path.join(BAK, name))
    im = trim(im)
    art_h = ART_H_BOSS if name in BOSSES else ART_H_NORMAL
    w, h = im.size
    art_w = max(1, int(round(w * art_h / float(h))))
    small = im.resize((art_w, art_h), Image.LANCZOS)
    # 硬 alpha
    a = small.split()[-1].point(lambda v: 255 if v >= 128 else 0)
    rgb = small.convert("RGB").quantize(colors=COLORS, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    out = Image.new("RGBA", (art_w, art_h))
    out.paste(rgb, (0, 0))
    out.putalpha(a)
    big = out.resize((art_w * 3, art_h * 3), Image.NEAREST)
    big.save(p)
    print("%s -> %dx%d (art %dx%d)" % (name, big.size[0], big.size[1], art_w, art_h))


if __name__ == "__main__":
    for f in sorted(glob.glob(os.path.join(SRC, "*.png"))):
        process(os.path.basename(f))
