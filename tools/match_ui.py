from PIL import Image
import numpy as np
anchor = np.array(Image.open(r"D:\Game\Godot\aiCE\ui-design\pixelwork\ui_pixel_640.png").convert('RGB')).astype(np.int32)
root = r"D:\Game\Godot\Game\zhenyaota\assets\ui"
def match(name, coarse=12):
    im = Image.open(root + "\\" + name).convert('RGBA')
    a = np.array(im).astype(np.int32)
    rgb = a[:, :, :3]; mask = a[:, :, 3] > 240
    ys, xs = np.where(mask)
    if len(xs) == 0:
        print(name, 'empty'); return
    h, w = rgb.shape[:2]
    # sample subset of opaque pixels
    idx = np.arange(len(xs))
    if len(idx) > 4000:
        idx = np.random.RandomState(0).choice(idx, 4000, replace=False)
    sy = ys[idx]; sx = xs[idx]; sc = rgb[sy, sx]
    best = (1e18, 0, 0)
    for oy in range(0, 1080 - h + 1, coarse):
        for ox in range(0, 1920 - w + 1, coarse):
            c = anchor[oy + sy, ox + sx]
            d = np.abs(c - sc).sum()
            if d < best[0]:
                best = (d, ox, oy)
    # refine
    d0, bx, by = best
    for oy in range(max(0, by - coarse), min(1080 - h, by + coarse) + 1):
        for ox in range(max(0, bx - coarse), min(1920 - w, bx + coarse) + 1):
            c = anchor[oy + sy, ox + sx]
            d = np.abs(c - sc).sum()
            if d < best[0]:
                best = (d, ox, oy)
    print(name, 'best pos', best[1], best[2], 'avgdiff', round(best[0] / (len(idx) * 3), 1), 'size', w, h)
for n in ['part_rightcol_3x.png', 'part_turn_3x.png', 'part_enemy_3x.png', 'bb_rack_plate_3x.png', 'bb_orb_plate_3x.png', 'bb_corner_bl_3x.png', 'bb_corner_br_3x.png']:
    match(n)
