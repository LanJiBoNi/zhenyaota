"""清理抠图残留的白边/亮边：把"紧贴透明区且偏亮偏灰"的边缘像素替换为相邻纯色像素的均值。"""
import sys
from PIL import Image


def defringe(src, dst, bright=196, sat_max=36, rings=2):
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    for _ in range(rings):
        fixes = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a < 12:
                    continue
                # 是否紧贴透明
                edge = False
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h:
                            if px[nx, ny][3] < 12:
                                edge = True
                if not edge:
                    continue
                mx, mn = max(r, g, b), min(r, g, b)
                if mx < bright or (mx - mn) > sat_max:
                    continue
                # 邻居里找"不亮"的纯色像素求均值
                acc = [0, 0, 0, 0]
                for dy in (-2, -1, 0, 1, 2):
                    for dx in (-2, -1, 0, 1, 2):
                        nx, ny = x + dx, y + dy
                        if not (0 <= nx < w and 0 <= ny < h):
                            continue
                        nr, ng, nb, na = px[nx, ny]
                        if na < 200:
                            continue
                        if max(nr, ng, nb) >= bright:
                            continue
                        acc[0] += nr
                        acc[1] += ng
                        acc[2] += nb
                        acc[3] += 1
                if acc[3] >= 2:
                    fixes.append((x, y, acc[0] // acc[3], acc[1] // acc[3], acc[2] // acc[3]))
        for x, y, r, g, b in fixes:
            px[x, y] = (r, g, b, 255)
        print("ring", _ + 1, "fixed", len(fixes))
    im.save(dst)


if __name__ == "__main__":
    defringe(sys.argv[1], sys.argv[2])
