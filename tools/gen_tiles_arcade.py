#!/usr/bin/env python3
"""Generates the pattern tables for the arcade BLOOD-8 cartridges:

  GALAX : 0 blank, 1/2 alien frames A/B, 3/4 ship left/right halves, 5 bullet,
          6 bomb, 7 star, 8 base wall, 9..18 digits, 19..44 A-Z (gold),
          45..70 a-z (mint), 71 '-', 72 '!'                        (73 tiles)
  HOPPER: 0 blank, 1 road, 2 grass, 3 home band, 4 car A, 5 car B, 6 runner,
          7..16 digits, 17..42 A-Z (gold), 43..68 a-z (mint),
          69 '-', 70 '!'                                           (71 tiles)
  COMMANDO: 0 blank, 1 ground top, 2 dirt, 3 platform, 4 block, 5 gate,
          6 head, 7/8 run frames, 9 jump body, 10/11 bullets, 12/13 soldier,
          14 gunner, 15/16 explosion, 17 tree, 18..27 digits, 28..53 A-Z,
          54..79 a-z, 80 '-', 81 '!'                               (82 tiles)

Writes tiles_galax.txt / tiles_hopper.txt (.byte lines for the assembler)
and tiles_galax_preview.png / tiles_hopper_preview.png.
"""
import os
import struct
import zlib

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


def blank():
    return [[0] * 8 for _ in range(8)]


def glyph(ch, ink, shadow=None):
    px = blank()
    rows = FONT[ch.upper()]
    if shadow is not None:
        for gy, row in enumerate(rows):
            for gx in range(5):
                if (row >> (4 - gx)) & 1:
                    x, y = gx + 2, gy + 1
                    if x < 8 and y < 8:
                        px[y][x] = shadow
    for gy, row in enumerate(rows):
        for gx in range(5):
            if (row >> (4 - gx)) & 1:
                px[gy][gx + 1] = ink
    return px


def art(s):
    rows = [r.strip().split() for r in s.strip().split("\n")]
    px = [[int(v) for v in r] for r in rows]
    assert len(px) == 8 and all(len(r) == 8 for r in px), "bad art"
    return px


def enc(px):
    out = []
    for r in range(8):
        b0 = b1 = 0
        for x in range(8):
            c = px[r][x]
            if c & 1:
                b0 |= 1 << (7 - x)
            if c & 2:
                b1 |= 1 << (7 - x)
        out += [b0, b1]
    return out


def write_set(name, tiles, outdir):
    blob = []
    for t in tiles:
        blob += enc(t)
    with open(os.path.join(outdir, "tiles_%s.txt" % name), "w") as f:
        for i in range(0, len(blob), 16):
            f.write("        .byte " + ", ".join("$%02X" % b for b in blob[i:i + 16]) + "\n")
    PAL = [(13, 15, 38), (228, 87, 63), (255, 212, 121), (95, 200, 184)]
    cols = 16
    rows = (len(tiles) + cols - 1) // cols
    sc = 4
    W, H = cols * 8 * sc, rows * 8 * sc
    img = [[PAL[0]] * W for _ in range(H)]
    for i, px in enumerate(tiles):
        ox, oy = (i % cols) * 8 * sc, (i // cols) * 8 * sc
        for y in range(8):
            for x in range(8):
                c = PAL[px[y][x]]
                for yy in range(sc):
                    for xx in range(sc):
                        img[oy + y * sc + yy][ox + x * sc + xx] = c
    raw = b"".join(b"\x00" + b"".join(bytes(p) for p in row) for row in img)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(os.path.join(outdir, "tiles_%s_preview.png" % name), "wb") as f:
        f.write(png)
    print("%s: %d tiles, %d bytes, preview %dx%d" % (name, len(tiles), len(blob), W, H))


def font_tail():
    t = []
    for ch in "0123456789":
        t.append(glyph(ch, 2, 1))
    for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
        t.append(glyph(ch, 2, 1))
    for ch in "abcdefghijklmnopqrstuvwxyz":
        t.append(glyph(ch, 3, 1))
    t.append(glyph('-', 2, 1))
    t.append(glyph('!', 2, 1))
    return t


# ---------------------------------------------------------------------------
# GALAX
# ---------------------------------------------------------------------------
G_ALIEN1 = """
0 0 0 0 0 0 0 0
0 2 0 0 0 0 2 0
0 0 2 0 0 2 0 0
0 0 2 2 2 2 0 0
0 2 2 1 1 2 2 0
2 2 2 2 2 2 2 2
0 2 0 2 2 0 2 0
0 0 2 0 0 2 0 0
"""
G_ALIEN2 = """
0 0 0 0 0 0 0 0
0 0 2 0 0 2 0 0
0 0 0 2 2 0 0 0
0 0 2 2 2 2 0 0
0 2 2 1 1 2 2 0
2 2 2 2 2 2 2 2
2 0 2 2 2 2 0 2
0 0 0 2 2 0 0 0
"""
G_SHIPL = """
0 0 0 0 0 0 0 3
0 0 0 0 0 0 3 3
0 0 0 0 0 3 3 2
0 0 0 0 3 3 2 2
0 0 0 3 3 2 2 2
0 0 3 3 2 2 1 1
0 3 3 2 2 1 1 1
3 3 2 2 1 1 1 1
"""
G_SHIPR = """
3 0 0 0 0 0 0 0
3 3 0 0 0 0 0 0
2 3 3 0 0 0 0 0
2 2 3 3 0 0 0 0
2 2 2 3 3 0 0 0
1 1 2 2 3 3 0 0
1 1 1 2 2 3 3 0
1 1 1 1 2 2 3 3
"""
G_BULLET = """
0 0 0 2 2 0 0 0
0 0 0 2 2 0 0 0
0 0 0 2 2 0 0 0
0 0 0 2 2 0 0 0
0 0 0 2 1 0 0 0
0 0 0 1 1 0 0 0
0 0 0 1 1 0 0 0
0 0 0 0 0 0 0 0
"""
G_BOMB = """
0 0 0 0 0 0 0 0
0 0 1 0 0 1 0 0
0 0 0 1 1 0 0 0
0 0 1 1 1 1 0 0
0 1 1 2 1 1 1 0
0 1 1 1 1 1 1 0
0 0 1 1 1 1 0 0
0 0 0 0 0 0 0 0
"""
G_STAR = """
0 0 0 0 0 0 0 0
0 0 0 3 0 0 0 0
0 0 0 0 3 0 0 0
0 3 0 0 0 0 3 0
0 0 3 0 0 3 0 0
0 0 0 3 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
G_BASE = """
2 2 2 2 2 2 2 2
1 1 1 1 1 1 1 1
0 1 0 1 0 1 0 1
0 1 0 1 0 1 0 1
0 1 0 1 0 1 0 1
0 1 0 1 0 1 0 1
0 1 0 1 0 1 0 1
0 1 0 1 0 1 0 1
"""
galax = [blank(), art(G_ALIEN1), art(G_ALIEN2), art(G_SHIPL), art(G_SHIPR),
         art(G_BULLET), art(G_BOMB), art(G_STAR), art(G_BASE)]
galax += font_tail()
assert len(galax) == 73, len(galax)

# ---------------------------------------------------------------------------
# HOPPER
# ---------------------------------------------------------------------------
H_ROAD = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
1 1 0 0 1 1 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
H_GRASS = """
0 0 0 0 0 0 0 0
0 0 3 0 0 0 0 0
0 0 0 0 0 0 3 0
0 0 0 0 0 0 0 0
0 3 0 0 0 0 0 0
0 0 0 0 0 3 0 0
0 0 0 0 0 0 0 0
0 0 0 3 0 0 0 0
"""
H_HOME = """
2 2 2 2 2 2 2 2
2 1 1 1 1 1 1 2
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
H_CAR1 = """
0 0 0 0 0 0 0 0
0 0 1 1 1 1 0 0
0 1 2 2 1 1 1 0
0 1 1 1 1 1 1 0
0 1 1 1 1 1 1 0
0 1 1 1 1 1 1 0
0 0 1 0 0 1 0 0
0 0 0 0 0 0 0 0
"""
H_CAR2 = """
0 0 0 0 0 0 0 0
0 2 2 2 2 2 0 0
0 2 1 2 2 2 0 0
0 2 1 2 2 2 0 0
0 2 2 2 2 2 0 0
0 2 2 2 2 2 0 0
0 0 2 0 0 2 0 0
0 0 0 0 0 0 0 0
"""
H_RUNNER = """
0 0 0 3 3 0 0 0
0 0 3 3 3 3 0 0
0 3 3 2 2 3 3 0
0 3 3 3 3 3 3 0
0 0 3 3 3 3 0 0
0 0 0 3 3 0 0 0
0 0 3 0 0 3 0 0
0 3 0 0 0 0 3 0
"""
hopper = [blank(), art(H_ROAD), art(H_GRASS), art(H_HOME), art(H_CAR1), art(H_CAR2),
          art(H_RUNNER)]
hopper += font_tail()
assert len(hopper) == 71, len(hopper)

# ---------------------------------------------------------------------------
# COMMANDO
# ---------------------------------------------------------------------------
C_GT = """
3 3 3 3 3 3 3 3
3 3 3 3 3 3 3 3
3 1 3 1 3 3 1 3
1 1 1 1 1 1 1 1
1 1 2 1 1 2 1 1
1 1 1 1 1 1 1 1
1 2 1 1 1 1 2 1
1 1 1 1 2 1 1 1
"""
C_GF = """
1 1 1 2 1 1 1 1
1 2 1 1 1 1 1 2
1 1 1 1 1 1 1 1
1 1 2 1 1 2 1 1
1 1 1 1 1 1 1 1
2 1 1 1 1 1 2 1
1 1 1 1 2 1 1 1
1 1 1 1 1 1 1 1
"""
C_PLAT = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
2 2 2 2 2 2 2 2
2 3 2 2 2 2 3 2
0 1 0 0 0 0 1 0
0 1 0 0 0 0 1 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
C_BLOCK = """
2 2 2 2 2 2 2 2
2 1 1 1 2 1 1 1
2 1 1 1 2 1 1 1
2 2 2 2 2 2 2 2
1 1 2 1 1 2 1 1
1 1 2 1 1 2 1 1
2 2 2 2 2 2 2 2
1 1 2 1 1 2 1 1
"""
C_GATE = """
2 2 2 2 2 2 2 2
2 1 1 1 1 1 1 2
2 1 1 1 1 1 1 2
2 1 2 1 1 2 1 2
2 1 2 1 1 2 1 2
2 1 2 1 1 2 1 2
2 1 2 1 1 2 1 2
2 1 2 1 1 2 1 2
"""
C_PHEAD = """
0 0 3 3 3 3 0 0
0 3 3 3 3 3 3 0
0 3 2 2 2 2 3 0
0 2 2 2 2 1 2 0
0 2 2 2 2 2 2 0
0 0 2 2 2 2 0 0
0 0 0 3 3 0 0 0
0 0 0 0 0 0 0 0
"""
C_PBODY1 = """
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 0 1 1 1 1 0 0
0 3 3 0 0 3 3 0
0 3 3 0 0 3 3 0
0 3 3 0 0 3 3 0
1 1 1 0 0 1 1 1
"""
C_PBODY2 = """
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 0 1 1 1 1 0 0
0 3 3 3 0 3 3 0
0 3 3 0 0 0 3 3
1 1 3 0 0 0 0 3
1 1 0 0 0 0 1 1
"""
C_PJUMP = """
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 3 2 2 2 2 3 0
0 0 1 1 1 1 0 0
0 1 1 1 1 1 1 0
0 3 3 0 0 3 3 0
1 1 3 0 0 3 1 1
1 1 0 0 0 0 1 1
"""
C_PBULLET = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 2 2 2 2 0 0
0 0 2 2 2 2 0 0
0 0 2 2 2 2 0 0
0 0 2 2 2 2 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
C_EBULLET = """
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 1 1 1 1 0 0
0 0 1 2 2 1 0 0
0 0 1 2 2 1 0 0
0 0 1 1 1 1 0 0
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
"""
C_SOL1 = """
0 0 1 1 1 1 0 0
0 1 1 1 1 1 1 0
0 2 2 2 2 2 1 0
0 2 2 2 2 2 1 0
0 1 1 1 1 1 1 0
0 0 1 1 1 1 0 0
0 2 2 0 0 2 2 0
2 2 2 0 0 2 2 2
"""
C_SOL2 = """
0 0 1 1 1 1 0 0
0 1 1 1 1 1 1 0
0 2 2 2 2 2 1 0
0 2 2 2 2 2 1 0
0 1 1 1 1 1 1 0
0 0 1 1 1 1 0 0
0 2 2 0 2 2 0 0
2 2 0 0 0 0 2 2
"""
C_GUN = """
0 0 2 2 2 2 0 0
0 2 2 2 2 2 2 0
0 2 1 1 1 1 2 0
1 1 1 1 1 1 2 0
1 1 2 2 2 2 2 0
0 1 2 2 2 2 1 0
0 1 1 0 0 1 1 0
1 1 1 0 0 1 1 1
"""
C_EX1 = """
0 0 0 2 2 0 0 0
0 2 0 2 2 0 2 0
0 0 1 3 3 1 0 0
2 2 3 2 2 3 2 2
2 2 3 2 2 3 2 2
0 0 1 3 3 1 0 0
0 2 0 2 2 0 2 0
0 0 0 2 2 0 0 0
"""
C_EX2 = """
0 0 0 0 0 0 0 0
0 2 0 0 0 0 2 0
0 0 1 2 2 1 0 0
0 0 2 3 3 2 0 0
0 0 2 3 3 2 0 0
0 0 1 2 2 1 0 0
0 2 0 0 0 0 2 0
0 0 0 0 0 0 0 0
"""
C_TREE = """
0 3 0 3 3 0 3 0
3 3 3 3 3 3 3 3
0 3 3 3 3 3 3 0
0 0 3 3 3 3 0 0
0 0 0 1 1 0 0 0
0 0 0 1 1 0 0 0
0 0 0 1 1 0 0 0
0 0 1 1 1 1 0 0
"""
commando = [blank(), art(C_GT), art(C_GF), art(C_PLAT), art(C_BLOCK), art(C_GATE),
            art(C_PHEAD), art(C_PBODY1), art(C_PBODY2), art(C_PJUMP),
            art(C_PBULLET), art(C_EBULLET), art(C_SOL1), art(C_SOL2), art(C_GUN),
            art(C_EX1), art(C_EX2), art(C_TREE)]
commando += font_tail()
assert len(commando) == 82, len(commando)

outdir = os.path.dirname(os.path.abspath(__file__))
write_set("galax", galax, outdir)
write_set("hopper", hopper, outdir)
write_set("commando", commando, outdir)
