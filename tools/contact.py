from PIL import Image, ImageDraw
import os, sys
root = sys.argv[1]
out = sys.argv[2]
files = sys.argv[3:]
cell = 260
cols = 4
rows = (len(files) + cols - 1) // cols
sheet = Image.new('RGB', (cols * cell, rows * (cell + 18)), (24, 22, 30))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(os.path.join(root, f)).convert('RGBA')
    im.thumbnail((cell - 8, cell - 8), Image.NEAREST)
    x = (i % cols) * cell + 4
    y = (i // cols) * (cell + 18) + 4
    bg = Image.new('RGBA', im.size, (60, 58, 70, 255))
    bg.alpha_composite(im)
    sheet.paste(bg.convert('RGB'), (x, y))
    d.text((x, y + cell - 6), os.path.basename(f), fill=(230, 220, 190))
sheet.save(out)
print('saved', out, sheet.size)