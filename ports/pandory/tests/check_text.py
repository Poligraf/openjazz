#!/usr/bin/env python3
# The highlighted row of the episode menu (black text on a white bar) must not
# turn into solid blocks. usage: check_text.py <1024x768 screenshot.bmp>
import struct, sys

data = open(sys.argv[1], 'rb').read()
off = struct.unpack_from('<I', data, 10)[0]
w, h = struct.unpack_from('<ii', data, 18)
bpp = struct.unpack_from('<H', data, 28)[0] // 8
pitch = (w * bpp + 3) & ~3

def luma(x, y):
    row = (h - 1 - y) if h > 0 else y
    p = off + row * pitch + x * bpp
    return sum(data[p:p + 3]) // 3

# the letters' area inside the bar: game pixels 18..172 x 36..46 at 3x, 32 px border
box = [luma(x, y) for y in range(24 + 3 * 29, 24 + 3 * 39) for x in range(32 + 3 * 9, 32 + 3 * 155)]
dark = sum(v < 64 for v in box) / len(box)
light = sum(v > 192 for v in box) / len(box)
print('highlighted row: %.0f%% dark, %.0f%% light' % (dark * 100, light * 100))
ok = 0.10 < dark < 0.50 and light > 0.45
print('ok' if ok else 'FAIL: the letters are not readable')
sys.exit(0 if ok else 1)
