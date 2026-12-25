#!/usr/bin/env python3
"""Reads `log` output (zero-page hex per frame) and prints COMMANDO events."""
import sys
def dec(z):
    return dict(PX=z[0], PY=z[1], ST=z[7], LIVES=z[11], CAM=z[12],
                HITMR=z[13], PAUSE=z[14], SPW=z[15],
                SC=z[46]*1000 + z[45]*100 + z[44]*10 + z[43])
prev = None
cur = None
cf = 0
for line in sys.stdin:
    p = line.split()
    if len(p) < 2: continue
    cf = int(p[0]); z = [int(p[1][i:i+2], 16) for i in range(0, 128, 2)]
    cur = dec(z)
    if prev:
        if cur["ST"] != prev["ST"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) ST {prev['ST']} -> {cur['ST']} cam {cur['CAM']:3d} score {cur['SC']:04d} lives {cur['LIVES']} enemies {cur['SPW']}")
        if cur["ST"] == prev["ST"] and cur["SC"] != prev["SC"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) SCORE {prev['SC']:04d} -> {cur['SC']:04d} (+{cur['SC']-prev['SC']}) cam {cur['CAM']:3d}")
        if cur["ST"] == prev["ST"] and cur["LIVES"] != prev["LIVES"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) LIFE {prev['LIVES']} -> {cur['LIVES']} cam {cur['CAM']:3d} score {cur['SC']:04d} PX {cur['PX']} PY {cur['PY']}")
        if cur["ST"] == 1 and prev["ST"] == 1 and cur["CAM"] != prev["CAM"] and cur["CAM"] % 20 == 0:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) cam {cur['CAM']:3d} PX {cur['PX']:3d} PY {cur['PY']:3d} score {cur['SC']:04d} lives {cur['LIVES']} enemies {cur['SPW']}")
    prev = cur
if cur:
    print(f"end cf {cf:4d} ({cf/60:5.2f}s) ST {cur['ST']} cam {cur['CAM']:3d} score {cur['SC']:04d} lives {cur['LIVES']} enemies {cur['SPW']}")
