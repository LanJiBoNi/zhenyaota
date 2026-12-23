from PIL import Image, ImageChops
a = Image.open(r"D:\Game\Godot\aiCE\ui-design\pixelwork\ui_pixel_640.png").convert('RGB')
for name in ['bg_shanqu', 'bg_shanping']:
    b = Image.open(rf"D:\Game\Godot\Game\zhenyaota\assets\bg\{name}.png").convert('RGB')
    b3 = b.resize((1920, 1080), Image.NEAREST)
    # regions likely pure bg: sky (x 500..1200,y 130..300), floor (x 600..1050, y 560..700)
    for box in [(400, 130, 1200, 300), (600, 560, 1050, 700), (300, 400, 900, 600)]:
        ca = a.crop(box); cb = b3.crop(box)
        diff = ImageChops.difference(ca, cb).convert('L')
        h = diff.histogram()
        same = sum(h[:12]) / sum(h)
        print(name, box, 'near-identical', round(same, 3))
    # save side by side
    out = Image.new('RGB', (1920, 2160))
    out.paste(a, (0, 0)); out.paste(b3, (0, 1080))
    out.resize((960, 1080)).save(rf"D:\Game\Godot\Game\zhenyaota\tools\_cmp_{name}.png")