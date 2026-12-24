#!/usr/bin/env python3
"""Reads `log` output (zero-page hex per frame) and prints GALAX events."""
import sys
def dec(z):
    return dict(SX=z[0], BLY=z[2], FR=z[3], FC=z[4], ALIVE=z[5], ST=z[10],
                WAVE=z[15], LIVES=z[16], HITMR=z[22],
                SC=z[52]*1000 + z[51]*100 + z[50]*10 + z[49])
prev = None
for line in sys.stdin:
    p = line.split()
    if len(p) < 2: continue
    cf = int(p[0]); z = [int(p[1][i:i+2], 16) for i in range(0, 128, 2)]
    cur = dec(z)
    if prev:
        if cur["ST"] != prev["ST"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) ST {prev['ST']} -> {cur['ST']} wave {cur['WAVE']} lives {cur['LIVES']} score {cur['SC']:04d} alive {cur['ALIVE']} FR {cur['FR']}")
        if cur["WAVE"] != prev["WAVE"] and cur["ST"] == prev["ST"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) WAVE {prev['WAVE']} -> {cur['WAVE']}")
        if cur["LIVES"] != prev["LIVES"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) LIFE {prev['LIVES']} -> {cur['LIVES']} score {cur['SC']:04d} wave {cur['WAVE']}")
        if cur["ALIVE"] != prev["ALIVE"] and cur["ST"] == 1:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) kill -> alive {cur['ALIVE']:2d} score {cur['SC']:04d} FC {cur['FC']} FR {cur['FR']}")
    prev = cur
