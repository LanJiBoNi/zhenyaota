"""给底栏托板（法宝轨 / 双球台）顶部加柔和 alpha 渐变，避免立绘被硬切直线截断。
用法: python tools/soften_plates.py  （幂等：始终从 *_base.png 生成）
"""
from PIL import Image
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, 'assets', 'ui')


def soften(name, ramp_top, ramp_bot):
    p = os.path.join(UI, name)
    bak_dir = os.path.join(ROOT, 'tools', 'plate_bak')
    os.makedirs(bak_dir, exist_ok=True)
    orig = os.path.join(bak_dir, name)
    if not os.path.exists(orig):
        Image.open(p).save(orig)
    im = Image.open(orig).convert('RGBA')
    a = im.getchannel('A')
    px = a.load()
    for y in range(a.height):
        if y < ramp_top:
            f = 0.0
        elif y >= ramp_bot:
            continue
        else:
            t = (y - ramp_top) / float(ramp_bot - ramp_top)
            f = t * t * (3 - 2 * t)          # smoothstep
        if f < 1.0:
            for x in range(a.width):
                px[x, y] = int(px[x, y] * f)
    im.putalpha(a)
    im.save(p)
    print(name, 'softened', ramp_top, ramp_bot)


if __name__ == '__main__':
    soften('bb_rack_plate_3x.png', 96, 210)
    soften('bb_orb_plate_3x.png', 96, 210)
