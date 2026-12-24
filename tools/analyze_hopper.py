#!/usr/bin/env python3
"""Reads `log` output (zero-page hex per frame) and prints HOPPER events."""
import sys
def dec(z):
    return dict(PX=z[0], PY=z[1], HOPT=z[4], ST=z[5], LIVES=z[9], LEVEL=z[10],
                SC=z[41]*1000 + z[40]*100 + z[39]*10 + z[38])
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
            print(f"cf {cf:4d} ({cf/60:5.2f}s) ST {prev['ST']} -> {cur['ST']} score {cur['SC']:04d} level {cur['LEVEL']} lives {cur['LIVES']}")
        # a goal bumps the score (and the level, until the level cap of 9)
        if cur["ST"] == prev["ST"] and (cur["SC"] != prev["SC"] or cur["LEVEL"] != prev["LEVEL"]):
            print(f"cf {cf:4d} ({cf/60:5.2f}s) GOAL -> score {cur['SC']:04d} level {cur['LEVEL']}")
        if cur["LIVES"] != prev["LIVES"] and cur["ST"] == prev["ST"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) CRASH -> lives {cur['LIVES']} score {cur['SC']:04d}")
    prev = cur
if cur:
    print(f"end cf {cf:4d} ({cf/60:5.2f}s) ST {cur['ST']} score {cur['SC']:04d} level {cur['LEVEL']} lives {cur['LIVES']}")
