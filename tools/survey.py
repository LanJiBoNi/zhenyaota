from PIL import Image
import glob, os, sys
root = sys.argv[1] if len(sys.argv) > 1 else r"D:\Game\Godot\Game\feng\art\pixel"
for d in ['bg', 'chars', 'enemies', 'cards', 'icons', 'frames', 'front', 'ui/cut']:
    print('==', d)
    p = os.path.join(root, d)
    if d == 'ui/cut':
        files = glob.glob(os.path.join(p, '**', '*.png'), recursive=True)
    else:
        files = glob.glob(os.path.join(p, '*.png'))
    for f in sorted(files):
        im = Image.open(f)
        print('  ', os.path.relpath(f, root), im.size, im.mode)