#!/usr/bin/env python3
"""Check a screenshot: integer scale means a centred picture of exact n x n blocks with black borders.
usage: check_picture.py shot.bmp gamew gameh"""
import struct, sys

def load(path):
    d = open(path, 'rb').read()
    off = struct.unpack_from('<I', d, 10)[0]
    w, h = struct.unpack_from('<ii', d, 18)
    bpp = struct.unpack_from('<H', d, 28)[0]
    step = bpp // 8
    stride = (w * step + 3) // 4 * 4
    rows = [d[off + y * stride: off + y * stride + w * step] for y in range(abs(h))]
    if h > 0:
        rows.reverse()
    return w, abs(h), [[r[x * step:x * step + 3] for x in range(w)] for r in rows]

W, H, img = load(sys.argv[1])
gw, gh = int(sys.argv[2]), int(sys.argv[3])
n = min(W // gw, H // gh)
x0, y0 = (W - gw * n) // 2, (H - gh * n) // 2
black = bytes(3)
bad = border = 0
colours = set()
for gy in range(gh):
    for gx in range(gw):
        block = {img[y0 + gy * n + j][x0 + gx * n + i] for j in range(n) for i in range(n)}
        bad += len(block) != 1
        colours |= block
for y in range(H):
    for x in range(W):
        if not (x0 <= x < x0 + gw * n and y0 <= y < y0 + gh * n) and img[y][x] != black:
            border += 1
ok = bad == 0 and border == 0 and len(colours) > 8
print('%s %dx%d game %dx%d %dx: %d uneven blocks, %d border pixels not black, %d colours'
      % ('ok  ' if ok else 'FAIL', W, H, gw, gh, n, bad, border, len(colours)))
sys.exit(0 if ok else 1)
