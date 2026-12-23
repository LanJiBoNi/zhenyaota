from PIL import Image
for name in ['bg_shanping', 'bg_yekong', 'bg_shanqu', 'bg_shitai', 'bg_shuangxue']:
    im = Image.open(rf"D:\Game\Godot\Game\zhenyaota\assets\bg\{name}.png").convert('RGB')
    w, h = im.size
    px = im.load()
    # find brightest 5% pixels in top 160 rows
    pts = []
    for y in range(0, 160):
        for x in range(w):
            r, g, b = px[x, y]
            pts.append((r + g + b, x, y))
    pts.sort(reverse=True)
    top = pts[:400]
    xs = [p[1] for p in top]; ys = [p[2] for p in top]
    print(name, 'brightest cluster center', (min(xs)+max(xs))//2, (min(ys)+max(ys))//2, 'bbox', min(xs), min(ys), max(xs), max(ys), 'avg lum', sum(p[0] for p in top)//len(top)//3)