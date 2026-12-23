"""重建完整的点阵字库 pixel_font（16px 单色，BMFont 文本 + PNG 图集）。
来源字：C:/Windows/Fonts/simhei.ttf，先与旧字库做对齐标定，再覆盖 GB2312 全集 + 项目全部用字。
用法: python tools/build_font.py
"""
import os, re, glob, shutil
import numpy as np
from PIL import Image, ImageFont, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FNT = os.path.join(ROOT, 'assets', 'fonts', 'pixel_font.fnt')
PNG = os.path.join(ROOT, 'assets', 'fonts', 'pixel_font.png')
BAK = os.path.join(ROOT, 'tools', '_font_bak')
os.makedirs(BAK, exist_ok=True)
if not os.path.exists(os.path.join(BAK, 'pixel_font.fnt')):
    shutil.copy2(FNT, os.path.join(BAK, 'pixel_font.fnt'))
    shutil.copy2(PNG, os.path.join(BAK, 'pixel_font.png'))

SIZE = 16
SRC = 'C:/Windows/Fonts/simhei.ttf'

# ---------- 1. 读取旧字库做标定 ----------
old_png = Image.open(os.path.join(BAK, 'pixel_font.png')).convert('RGBA')
old_a = np.array(old_png)[:, :, 3] > 127
old = {}
for line in open(os.path.join(BAK, 'pixel_font.fnt'), encoding='utf-8', errors='ignore'):
    m = re.match(r'char id=(\d+) x=(\d+) y=(\d+) width=(\d+) height=(\d+) xoffset=(-?\d+) yoffset=(-?\d+) xadvance=(-?\d+)', line)
    if m:
        cid, x, y, w, h, xo, yo, xa = map(int, m.groups())
        old[cid] = (x, y, w, h, xo, yo, xa)

def old_mask(ch):
    cid = ord(ch)
    if cid not in old:
        return None
    x, y, w, h, xo, yo, xa = old[cid]
    cell = np.zeros((SIZE, SIZE), bool)
    if w == 0 or h == 0:
        return cell
    sub = old_a[y:y + h, x:x + w]
    for j in range(h):
        for i in range(w):
            yy, xx = yo + j, xo + i
            if 0 <= yy < SIZE and 0 <= xx < SIZE:
                cell[yy, xx] = sub[j, i]
    return cell

def render(ch, font, thresh, dx, dy):
    """返回 16x16 bool 单元；以基线 base=13 对齐。"""
    im = Image.new('L', (32, 32), 0)
    d = ImageDraw.Draw(im)
    d.text((8 + dx, dy), ch, font=font, fill=255)
    a = np.array(im) >= thresh
    ys, xs = np.nonzero(a)
    cell = np.zeros((SIZE, SIZE), bool)
    if len(xs) == 0:
        return cell, 0, 0, 0, 0
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    w, h = x1 - x0, y1 - y0
    xo = x0 - 8
    yo = y0 - 0
    # 裁进 16x16 单元
    for j in range(h):
        for i in range(w):
            yy, xx = yo + j, xo + i
            if 0 <= yy < SIZE and 0 <= xx < SIZE:
                cell[yy, xx] = a[y0 + j, x0 + i]
    return cell, w, h, xo, yo

sample = '镇妖塔斩灵剑御气诀护体妖王裂隙回春丹符石一三七八九层塔主伏诛山门试炼坊市洞府宝箱奇遇结算'
sample = ''.join([c for c in sample if ord(c) in old])
best = None
for thresh in (80, 100, 120, 140, 160):
    for dx in (0, -1, 1):
        for dy in (0, 1, 2):
            font = ImageFont.truetype(SRC, SIZE)
            inter = union = 0
            for ch in sample:
                om = old_mask(ch)
                if om is None or om.sum() == 0:
                    continue
                nm, *_ = render(ch, font, thresh, dx, dy)
                inter += int((om & nm).sum())
                union += int((om | nm).sum())
            iou = inter / max(1, union)
            if best is None or iou > best[0]:
                best = (iou, thresh, dx, dy)
print('calib best:', best)
IOU, THRESH, DX, DY = best

# ---------- 2. 字符集 ----------
charset = set()
for c in range(32, 127):
    charset.add(chr(c))
for hi in range(0xB0, 0xF8):
    for lo in range(0xA1, 0xFF):
        try:
            charset.add(bytes([hi, lo]).decode('gb2312'))
        except Exception:
            pass
# 全角标点 / 常用符号
for c in '　、。·ˉˇ¨〃々—～‖…‘’“”〔〕〈〉《》「」『』〖〗【】±×÷∶∧∨∑∏∪∩∈∷√⊥∥∠⌒⊙∫∮≡≌≈∽∝≠≮≯≤≥∞∵∴♂♀°′″℃＄¤￠￡‰§№☆★○●◎◇◆□■△▲※→←↑↓〓！＂＃￥％＆＇（）＊＋，－．／：；＜＝＞？＠［＼］＾＿｀｛｜｝￣':
    charset.add(c)
# 项目用到的全部字符
files = glob.glob(os.path.join(ROOT, 'data', '*.json')) + glob.glob(os.path.join(ROOT, 'scripts', '**', '*.gd'), recursive=True)
for f in files:
    for ch in open(f, encoding='utf-8').read():
        if ord(ch) >= 32:
            charset.add(ch)
charset.discard('\n')
charset.discard('\r')
charset.discard('\t')
chars = sorted(charset, key=ord)
print('glyphs:', len(chars))

# ---------- 3. 渲染新图集 ----------
COLS = 16
PITCH = 17
rows = (len(chars) + COLS - 1) // COLS
W = COLS * PITCH + 1
H = rows * PITCH + 1
atlas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
font = ImageFont.truetype(SRC, SIZE)
px = atlas.load()
lines = []
lines.append('info face="zhenyaota-pixel" size=16 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=0')
lines.append('common lineHeight=16 base=13 scaleW=%d scaleH=%d pages=1 packed=0' % (W, H))
lines.append('page id=0 file="pixel_font.png"')
lines.append('chars count=%d' % len(chars))
for k, ch in enumerate(chars):
    im = Image.new('L', (32, 32), 0)
    d = ImageDraw.Draw(im)
    d.text((8 + DX, DY), ch, font=font, fill=255)
    a = np.array(im) >= THRESH
    ys, xs = np.nonzero(a)
    col = k % COLS
    row = k // COLS
    cx = col * PITCH
    cy = row * PITCH
    if len(xs) == 0:
        lines.append('char id=%d x=%d y=%d width=0 height=0 xoffset=0 yoffset=0 xadvance=16 page=0 chnl=0' % (ord(ch), cx, cy))
        continue
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    w, h = x1 - x0, y1 - y0
    xo = x0 - 8
    yo = y0
    for j in range(h):
        for i in range(w):
            if a[y0 + j, x0 + i]:
                px[cx + i, cy + j] = (255, 255, 255, 255)
    lines.append('char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=%d xadvance=16 page=0 chnl=0' % (ord(ch), cx, cy, w, h, xo, yo))

atlas.save(PNG)
open(FNT, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
print('atlas:', atlas.size, 'fnt lines:', len(lines))