#!/usr/bin/env python3
"""Sample the BLOOD-8 cartridge state across the film and flag stalls."""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BLOOD = os.path.expanduser("~/.blood/bin/blood")
STEP = int(sys.argv[1]) if len(sys.argv) > 1 else 90

env = dict(os.environ)
env["PATH"] = os.path.expanduser("~/.blood/bin") + ":" + env.get("PATH", "")


def sample(cf):
    out = subprocess.run([BLOOD, "run", "blood8.main", "--", "map", str(cf)],
                         cwd=ROOT, capture_output=True, text=True, env=env).stdout
    v = {}
    for k, val in re.findall(r"(\w+)=(\d+)", out):
        v[k] = int(val)
    bricks = 0
    for line in out.splitlines():
        if re.match(r"^r[2-6]:", line):
            tiles = line.split()[1:]
            bricks += sum(1 for t in tiles if t != "00")
        if re.match(r"^r0:", line):
            toks = line.split()[1:]
            v["score"] = "".join(str(int(t, 16) - 8) for t in toks[1:5])
            v["lives"] = sum(1 for t in toks[15:18] if int(t, 16) == 72)
    v["tiles"] = bricks // 2
    return v


print(f"{'cf':>5} {'sec':>5} {'ST':>2} {'score':>5} {'lives':>5} {'bricks':>6} {'BRKL':>4} "
      f"{'level':>5} {'VX':>4} {'VY':>4} {'BX':>3} {'BY':>3} {'PADX':>4}")
prev_tiles = None
prev_cf = 0
last_hit_cf = 0
max_gap = 0
for cf in range(0, 3601, STEP):
    v = sample(cf)
    r0 = v
    # score digits come from the map dump; re-run not needed: decode from tiles is
    # not stored, so read raw line via a second lightweight pass only when needed
    print(f"{cf:5d} {cf / 60.0:5.1f} {v.get('ST', -1):2d} {v.get('score', '?'):>5} {v.get('lives', -1):5d} {v['tiles']:6d} "
          f"{v.get('BRKL', -1):4d} {v.get('LEVEL', -1):5d} {v.get('VX', -1):4d} {v.get('VY', -1):4d} "
          f"{v.get('BX', -1):3d} {v.get('BY', -1):3d} {v.get('PADX', -1):4d}")
    if v.get("ST") == 1:
        if prev_tiles is None or v["tiles"] < prev_tiles:
            last_hit_cf = cf
        gap = cf - last_hit_cf
        if gap > max_gap:
            max_gap = gap
        if gap > 300:
            print(f"       ^ no brick broken for {gap / 60.0:.2f} s")
    else:
        last_hit_cf = cf
    prev_tiles = v["tiles"]
print(f"max time between brick hits while playing: {max_gap / 60.0:.2f} s")
