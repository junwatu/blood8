#!/usr/bin/env python3
"""Reads `log` output (zero-page hex per frame) and prints VOLLEY score events."""
import sys
def s(v): return v - 256 if v > 128 else v
prev = None
for line in sys.stdin:
    p = line.split()
    if len(p) < 2: continue
    cf = int(p[0]); b = [int(p[1][i:i+2], 16) for i in range(0, 88, 2)]
    cur = dict(BX=b[0], BY=b[1], VX=s(b[2]), VY=s(b[3]), P1Y=b[4], P2Y=b[5], S1=b[6], S2=b[7], ST=b[8], SERVE=b[12], WWIN=b[41])
    if prev:
        if cur["S1"] != prev["S1"] or cur["S2"] != prev["S2"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) POINT -> {cur['S1']}-{cur['S2']}")
        if cur["ST"] != prev["ST"]:
            print(f"cf {cf:4d} ({cf/60:5.2f}s) ST {prev['ST']} -> {cur['ST']} WWIN={cur['WWIN']} score {cur['S1']}-{cur['S2']}")
    prev = cur
