"""镇妖塔 素材预处理脚本
用法: python tools/prep_assets.py
把选定的旧工程美术 + AI 生成底图统一处理成 3x 像素资产。
"""
from PIL import Image
import os, collections, shutil, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD = r"D:\Game\Godot\Game\feng\art\pixel"
A = os.path.join(ROOT, 'assets')
TOOLS = os.path.join(ROOT, 'tools')


def pixelize(im, lw, lh, colors=48):
    """BOX 降采样到逻辑网格 -> MEDIANCUT 量化 -> 返回逻辑图"""
    if im.mode == 'RGBA':
        bg = Image.new('RGBA', im.size, (0, 0, 0, 255))
        bg.alpha_composite(im)
        im = bg.convert('RGB')
    else:
        im = im.convert('RGB')
    small = im.resize((lw, lh), Image.BOX)
    q = small.quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.NONE)
    return q.convert('RGB')


def up3(im):
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


def load3(path_like):
    im = Image.open(path_like)
    if im.mode == 'RGBA':
        bg = Image.new('RGBA', im.size, (0, 0, 0, 255))
        bg.alpha_composite(im)
        im = bg.convert('RGB')
    else:
        im = im.convert('RGB')
    return im


def upscale_existing(src, dst, scale=3):
    im = Image.open(src).convert('RGBA')
    im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    im.save(dst)
    print('up', os.path.basename(dst), im.size)


def make_bg(src, dst, lw=640, lh=360, colors=48):
    im = load3(src)
    # cover-crop to 16:9
    target = lw / lh
    w, h = im.size
    if w / h > target:
        nw = int(h * target)
        im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = int(w / target)
        im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    small = pixelize(im, lw, lh, colors)
    out = up3(small)
    out.save(dst)
    print('bg', os.path.basename(dst), out.size)


def cut_white(im, tol=28):
    """从四角泛洪去掉白色背景，返回 RGBA"""
    im = im.convert('RGBA')
    w, h = im.size
    px = im.load()
    seen = [[False] * w for _ in range(h)]
    dq = collections.deque()
    for x in range(w):
        dq.append((x, 0)); dq.append((x, h - 1))
    for y in range(h):
        dq.append((0, y)); dq.append((w - 1, y))
    while dq:
        x, y = dq.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or seen[y][x]:
            continue
        r, g, b, a = px[x, y]
        if r > 255 - tol * 2.5 and g > 255 - tol * 2.5 and b > 255 - tol * 2.5:
            seen[y][x] = True
            px[x, y] = (r, g, b, 0)
            dq.append((x + 1, y)); dq.append((x - 1, y)); dq.append((x, y + 1)); dq.append((x, y - 1))
    return im


def soften_alpha(im):
    """去白边：半透明边缘像素向深色靠拢"""
    im = im.convert('RGBA')
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                k = a / 255.0
                px[x, y] = (int(r * k), int(g * k), int(b * k), a)
    return im


def make_enemy_hd(src, dst, lw=170):
    im = Image.open(src)
    im = cut_white(im)
    im = soften_alpha(im)
    bbox = im.getbbox()
    im = im.crop(bbox)
    lh = int(lw * im.height / im.width)
    # 预乘 alpha 防止黑边，直接缩放 RGBA
    small = im.resize((lw, lh), Image.BOX)
    # 量化 RGB（保留 alpha）
    rgb = small.convert('RGB').quantize(colors=48, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    out = rgb.resize((lw * 3, lh * 3), Image.NEAREST).convert('RGBA')
    out.putalpha(small.split()[3].resize((lw * 3, lh * 3), Image.NEAREST))
    out.save(dst)
    print('enemy', os.path.basename(dst), out.size)


def clean_top_chrome():
    src = os.path.join(A, 'ui', 'part_edge_top_3x.png')
    im = Image.open(src).convert('RGBA')
    px = im.load()
    # 锚点顶栏里残留了一块月亮碎片（x 1245..1430, y 60..132），抹成透明
    for y in range(38, 132):
        for x in range(1236, 1414):
            px[x, y] = (0, 0, 0, 0)
    for y in range(92, 132):
        for x in range(1414, 1442):
            r, g, b, a = px[x, y]
            if a > 0 and r > 95 and g > 90 and b > 80 and abs(r - g) < 45:
                px[x, y] = (0, 0, 0, 0)
    im.save(os.path.join(A, 'ui', 'top_chrome.png'))
    print('cleaned top_chrome')


def main():
    os.makedirs(os.path.join(A, 'cards'), exist_ok=True)
    # 卡面
    for f in os.listdir(os.path.join(OLD, 'cards')):
        if f.endswith('.png'):
            shutil.copyfile(os.path.join(OLD, 'cards', f), os.path.join(A, 'cards', f))
    # 战斗底图（AI 去人物底图）
    gen = os.path.join(TOOLS, '_gen_battlebg.png')
    if os.path.exists(gen):
        make_bg(gen, os.path.join(A, 'bg', 'battle_bg.png'))
    # 其它界面底图：旧图放大 3x
    for name, dst in [
        ('bg_yekong', 'title_bg'), ('bg_shanqu', 'map_bg'), ('bg_diantang', 'shop_bg'),
        ('bg_dongku', 'rest_bg'), ('bg_shitai', 'event_bg'), ('bg_shiping', 'chest_bg'),
        ('bg_shuangxue', 'boss_bg'), ('bg_shanping', 'mountain_bg'),
    ]:
        upscale_existing(os.path.join(A, 'bg', name + '.png'), os.path.join(A, 'bg', dst + '.png'))
    # 主角
    upscale_existing(os.path.join(A, 'chars', 'chr_sword.png'), os.path.join(A, 'chars', 'hero_battle.png'), 3)
    upscale_existing(os.path.join(A, 'chars', 'chr_jian_portrait_1x.png'), os.path.join(A, 'chars', 'hero_title.png'), 4)
    upscale_existing(os.path.join(A, 'chars', 'chr_jian_portrait_1x.png'), os.path.join(A, 'chars', 'hero_face.png'), 3)
    # 新敌人生成图
    for name, out in [('_gen_kumian.png', 'emy_kumian.png'), ('_gen_xuemu.png', 'emy_xuemu.png')]:
        p = os.path.join(TOOLS, name)
        if os.path.exists(p):
            make_enemy_hd(p, os.path.join(A, 'enemies', out))
    clean_top_chrome()


if __name__ == '__main__':
    main()