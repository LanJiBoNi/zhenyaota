"""检查字符串里是否有 pixel_font 缺失的字形。
用法: python tools/check_font.py
"""
import re, os, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fnt = os.path.join(ROOT, 'assets', 'fonts', 'pixel_font.fnt')
covered = set()
for line in open(fnt, encoding='utf-8', errors='ignore'):
    m = re.match(r'char id=(\d+)', line)
    if m:
        covered.add(chr(int(m.group(1))))

missing = {}
files = glob.glob(os.path.join(ROOT, 'data', '*.json')) + glob.glob(os.path.join(ROOT, 'scripts', '**', '*.gd'), recursive=True)
for f in files:
    txt = open(f, encoding='utf-8').read()
    for ch in txt:
        if ord(ch) > 127 and ch not in covered:
            missing.setdefault(ch, set()).add(os.path.relpath(f, ROOT))
if not missing:
    print('OK: all glyphs covered')
else:
    for ch, fs in sorted(missing.items()):
        print('MISSING', repr(ch), hex(ord(ch)), sorted(fs)[:3])