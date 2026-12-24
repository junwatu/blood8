#!/usr/bin/env python3
"""Generates the BLOOD-8 pattern table (73 8x8 2bpp tiles) as .byte lines for the
cartridge assembler, plus a preview PNG of the tile sheet."""
import struct, zlib, sys, os

FONT = {
 'A':[14,17,17,31,17,17,17],'B':[30,17,17,30,17,17,30],'C':[14,17,16,16,16,17,14],
 'D':[30,17,17,17,17,17,30],'E':[31,16,16,30,16,16,31],'F':[31,16,16,30,16,16,16],
 'G':[14,17,16,23,17,17,14],'H':[17,17,17,31,17,17,17],'I':[14,4,4,4,4,4,14],
 'J':[7,2,2,2,2,18,12],'K':[17,18,20,24,20,18,17],'L':[16,16,16,16,16,16,31],
 'M':[17,27,21,21,17,17,17],'N':[17,25,21,19,17,17,17],'O':[14,17,17,17,17,17,14],
 'P':[30,17,17,30,16,16,16],'Q':[14,17,17,17,21,18,13],'R':[30,17,17,30,20,18,17],
 'S':[15,16,16,14,1,1,30],'T':[31,4,4,4,4,4,4],'U':[17,17,17,17,17,17,14],
 'V':[17,17,17,17,17,10,4],'W':[17,17,17,21,21,27,17],'X':[17,17,10,4,10,17,17],
 'Y':[17,17,10,4,4,4,4],'Z':[31,1,2,4,8,16,31],
 '0':[14,17,19,21,25,17,14],'1':[4,12,4,4,4,4,14],'2':[14,17,1,2,4,8,31],
 '3':[30,1,1,14,1,1,30],'4':[2,6,10,18,31,2,2],'5':[31,16,30,1,1,17,14],
 '6':[14,16,16,30,17,17,14],'7':[31,1,2,4,8,8,8],'8':[14,17,17,14,17,17,14],
 '9':[14,17,17,15,1,1,14],'-':[0,0,0,31,0,0,0],'!':[4,4,4,4,4,0,4],
}

def blank(): return [[0]*8 for _ in range(8)]

def glyph(ch, ink, shadow=None):
    px = blank()
    rows = FONT[ch.upper()]
    if shadow is not None:
        for gy,row in enumerate(rows):
            for gx in range(5):
                if (row>>(4-gx))&1:
                    x,y = gx+2, gy+1
                    if x<8 and y<8: px[y][x] = shadow
    for gy,row in enumerate(rows):
        for gx in range(5):
            if (row>>(4-gx))&1:
                px[gy][gx+1] = ink
    return px

def art(s):
    rows = [r.strip().split() for r in s.strip().split('\n')]
    px = [[int(v) for v in r] for r in rows]
    assert len(px)==8 and all(len(r)==8 for r in px), "bad art"
    return px

BRICK_L = """
0 2 2 2 2 2 2 2
0 1 1 1 1 1 1 1
0 1 1 1 1 1 1 1
0 1 3 1 1 1 1 1
0 1 1 1 1 1 1 1
0 1 1 1 1 1 1 1
0 1 1 1 1 1 1 1
0 0 0 0 0 0 0 0
"""
BRICK_R = """
2 2 2 2 2 2 2 0
1 1 1 1 1 1 1 0
1 1 1 1 1 1 1 0
1 1 1 1 1 3 1 0
1 1 1 1 1 1 1 0
1 1 1 1 1 1 1 0
1 1 1 1 1 1 1 0
0 0 0 0 0 0 0 0
"""
MBRICK_L = """
0 2 2 2 2 2 2 2
0 3 3 3 3 3 3 3
0 3 3 3 3 3 3 3
0 3 2 3 3 3 3 3
0 3 3 3 3 3 3 3
0 3 3 3 3 3 3 3
0 3 3 3 3 3 3 3
0 0 0 0 0 0 0 0
"""
MBRICK_R = """
2 2 2 2 2 2 2 0
3 3 3 3 3 3 3 0
3 3 3 3 3 3 3 0
3 3 3 3 3 2 3 0
3 3 3 3 3 3 3 0
3 3 3 3 3 3 3 0
3 3 3 3 3 3 3 0
0 0 0 0 0 0 0 0
"""
PAD_L = """
0 0 3 3 3 3 3 3
0 2 2 2 2 2 2 2
0 2 2 2 2 2 2 2
0 2 2 2 2 2 2 2
0 2 2 2 2 2 2 2
0 1 1 1 1 1 1 1
0 1 1 1 1 1 1 1
0 0 0 0 0 0 0 0
"""
PAD_R = """
3 3 3 3 3 3 0 0
2 2 2 2 2 2 2 0
2 2 2 2 2 2 2 0
2 2 2 2 2 2 2 0
2 2 2 2 2 2 2 0
1 1 1 1 1 1 1 0
1 1 1 1 1 1 1 0
0 0 0 0 0 0 0 0
"""
BALL = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 3 2 0 0 0
0 0 3 2 2 2 0 0
0 0 2 2 2 2 0 0
0 0 0 2 2 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
LIFE = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 3 3 3 3 3 3 0
0 2 2 2 2 2 2 0
0 2 2 2 2 2 2 0
0 1 1 1 1 1 1 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""

tiles = [blank(),
         art(BRICK_L), art(BRICK_R), art(MBRICK_L), art(MBRICK_R),
         art(PAD_L), art(PAD_R), art(BALL)]
for ch in "0123456789": tiles.append(glyph(ch, 2, 1))
for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ": tiles.append(glyph(ch, 2, 1))
for ch in "abcdefghijklmnopqrstuvwxyz": tiles.append(glyph(ch, 3, 1))
tiles.append(glyph('-', 2, 1))
tiles.append(glyph('!', 2, 1))
tiles.append(art(LIFE))
assert len(tiles) == 73, len(tiles)

def enc(px):
    out = []
    for r in range(8):
        b0 = b1 = 0
        for x in range(8):
            c = px[r][x]
            if c & 1: b0 |= 1 << (7-x)
            if c & 2: b1 |= 1 << (7-x)
        out += [b0, b1]
    return out

blob = []
for t in tiles: blob += enc(t)

outdir = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(outdir, "tiles_inc.txt"), "w") as f:
    for i in range(0, len(blob), 16):
        f.write("        .byte " + ", ".join("$%02X" % b for b in blob[i:i+16]) + "\n")

# preview PNG: 16 columns x 5 rows, scale 4, dark background
PAL = [(13,15,38),(228,87,63),(255,212,121),(95,200,184)]
cols, rows, sc = 16, 5, 4
W, H = cols*8*sc, rows*8*sc
img = [[PAL[0]]*W for _ in range(H)]
for i, px in enumerate(tiles):
    ox, oy = (i % cols)*8*sc, (i // cols)*8*sc
    for y in range(8):
        for x in range(8):
            c = PAL[px[y][x]]
            for yy in range(sc):
                for xx in range(sc):
                    img[oy+y*sc+yy][ox+x*sc+xx] = c
raw = b"".join(b"\x00" + b"".join(bytes(p) for p in row) for row in img)
def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) \
    + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
with open(os.path.join(outdir, "tiles_preview.png"), "wb") as f: f.write(png)
print("tiles:", len(tiles), "bytes:", len(blob), "preview:", W, "x", H)
