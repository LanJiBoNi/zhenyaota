from PIL import Image
import os, sys
d = r'D:\Game\Godot\Game\zhenyaota\assets\enemies'
for n in sorted(os.listdir(d)):
    if n.endswith('.png'):
        im = Image.open(os.path.join(d, n))
        print(n, im.size, im.mode, 'alpha', im.split()[3].getextrema(), 'corner', im.getpixel((3, 3)), 'bbox', im.getbbox())