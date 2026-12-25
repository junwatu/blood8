#!/usr/bin/env python3
"""Generates the COMMANDO stage for BLOOD-8.

  tools/level_commando.txt : 250 columns x 14 rows (rows 1..14), column-major,
                             one tile byte per cell, .byte lines for the assembler
  tools/entab_commando.txt : enemy spawn table, 3 bytes per entry
                             (world column, type 1 soldier / 2 gunner, row), $FF ends

The stage is a side-scrolling run-and-gun strip: six ground segments separated by
pits, one-way platform clusters (row 10 reachable from the ground, row 8 reachable
from row 10), solid block walls, decorative trees and a fortress at the far end.
"""
import os

NC = 250
T_GT, T_GF, T_PLAT, T_BLOCK, T_GATE, T_TREE = 1, 2, 3, 4, 5, 17

GROUNDS = [(0, 27), (31, 63), (68, 107), (112, 160), (164, 204), (207, 249)]
PLATS = [(10, 8, 13), (10, 18, 22), (8, 19, 21), (10, 35, 40), (8, 36, 39),
         (10, 46, 50), (10, 74, 80), (8, 76, 80), (10, 88, 92), (8, 89, 91),
         (10, 120, 126), (8, 122, 126), (10, 132, 137), (10, 146, 151),
         (8, 147, 151), (10, 172, 178), (8, 175, 178), (10, 186, 191),
         (10, 214, 220), (8, 216, 219), (10, 228, 233)]
BLOCKS = [(52, 53, 11, 12), (96, 97, 11, 12), (153, 154, 12, 12),
          (194, 195, 11, 12), (236, 237, 11, 12)]
TREES = [5, 16, 24, 33, 42, 55, 70, 84, 100, 116, 130, 150, 170, 180, 192, 202,
         216, 222, 232, 242]
FORT = (246, 249, 3, 12)          # cols, rows: solid block wall
GATE = (247, 248, 9, 12)          # cols, rows: gate tiles in the wall

GUNNERS = [(10, 10), (20, 8), (37, 10), (38, 8), (48, 10), (77, 8), (79, 10),
           (90, 8), (123, 10), (124, 8), (134, 10), (148, 10), (150, 8),
           (176, 8), (189, 10), (215, 10), (217, 8), (230, 10)]
SOLDIERS = [14, 26, 34, 41, 50, 62, 79, 83, 86, 104, 106, 114, 124, 128, 143,
            152, 155, 176, 180, 183, 186, 191, 204, 210, 220, 226, 234]

tiles = [[0] * 14 for _ in range(NC)]   # tiles[c][r-1]

for a, b in GROUNDS:
    for c in range(a, b + 1):
        tiles[c][13 - 1] = T_GT
        tiles[c][14 - 1] = T_GF
for row, a, b in PLATS:
    for c in range(a, b + 1):
        assert tiles[c][row - 1] == 0
        tiles[c][row - 1] = T_PLAT
for a, b, r0, r1 in BLOCKS:
    for c in range(a, b + 1):
        for r in range(r0, r1 + 1):
            assert tiles[c][r - 1] == 0
            tiles[c][r - 1] = T_BLOCK
for c in TREES:
    assert tiles[c][12 - 1] == 0 and tiles[c][13 - 1] == T_GT, c
    tiles[c][12 - 1] = T_TREE
a, b, r0, r1 = FORT
for c in range(a, b + 1):
    for r in range(r0, r1 + 1):
        tiles[c][r - 1] = T_BLOCK
a, b, r0, r1 = GATE
for c in range(a, b + 1):
    for r in range(r0, r1 + 1):
        tiles[c][r - 1] = T_GATE

enemies = [(c, 2, r) for c, r in GUNNERS] + [(c, 1, 13) for c in SOLDIERS]
enemies.sort()
assert all(0 <= e[0] <= 254 for e in enemies)
assert len(enemies) < 80

out = []
flat = [v for c in range(NC) for v in tiles[c]]
for i in range(0, len(flat), 16):
    out.append("        .byte " + ", ".join("$%02X" % v for v in flat[i:i + 16]))
here = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(here, "level_commando.txt"), "w").write("\n".join(out) + "\n")

eb = []
for c, t, r in enemies:
    eb += [c, t, r]
eb.append(0xFF)
out2 = []
for i in range(0, len(eb), 16):
    out2.append("        .byte " + ", ".join("$%02X" % v for v in eb[i:i + 16]))
open(os.path.join(here, "entab_commando.txt"), "w").write("\n".join(out2) + "\n")

names = {0: ' ', T_GT: '_', T_GF: '#', T_PLAT: '-', T_BLOCK: 'B', T_GATE: 'G', T_TREE: 'T'}
print("level: %d cols x 14 rows = %d bytes, %d enemies" % (NC, len(flat), len(enemies)))
for r in range(1, 15):
    print("%2d %s" % (r, "".join(names[tiles[c][r - 1]] for c in range(0, 60))))
