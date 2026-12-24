#!/usr/bin/env python3
"""Tuning harness for VOLLEY: patches the AI tunables + bot aim cycle, rebuilds
the cart, runs a 60 s headless match and reports the point timeline.

Usage: sweep_volley.py [frames]
Reads configs from a JSON list on stdin: [{"react":112,"step":2,"err":[251,0,5,0],
"aims":[10,0,-3,-12],"period":75}, ...]
"""
import json
import os
import re
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
asm = os.path.join(here, "volley.asm")
bots = os.path.join(root, "bots.blood")
orig_asm = open(asm).read()
orig_bots = open(bots).read()
fr = int(sys.argv[1]) if len(sys.argv) > 1 else 3600
env = dict(os.environ)
env["PATH"] = os.path.expanduser("~/.blood/bin") + ":" + env.get("PATH", "")

AIM_RE = re.compile(r"    let phase = \(cf / \d+\) % 4\n    let aim = if phase == 0 \{ [-0-9]+ \} else if phase == 1 \{ [-0-9]+ \} else if phase == 2 \{ [-0-9]+ \} else \{ [-0-9]+ \}")
AIM_NEW = ("    let phase = (cf / %d) %% 4\n"
           "    let aim = if phase == 0 { %d } else if phase == 1 { %d } else if phase == 2 { %d } else { %d }")


def patch(cfg):
    a = orig_asm
    a = re.sub(r"AI_REACT = \d+", "AI_REACT = %d" % cfg["react"], a, count=1)
    a = re.sub(r"AI_STEP  = \d+", "AI_STEP  = %d" % cfg["step"], a, count=1)
    a = re.sub(r"\.byte [-\d, ]+   ; tune:err",
               ".byte %s   ; tune:err" % ", ".join(str(v) for v in cfg["err"]), a, count=1)
    open(asm, "w").write(a)
    aims = cfg["aims"]
    b, n = AIM_RE.subn(AIM_NEW % (cfg["period"], aims[0], aims[1], aims[2], aims[3]), orig_bots, count=1)
    assert n == 1, "aim regex did not match"
    open(bots, "w").write(b)


def run():
    subprocess.run(["python3", os.path.join(here, "build_cart.py"), "volley"],
                   check=True, stdout=subprocess.DEVNULL)
    p = subprocess.run(["blood", "run", "blood8.main", "--", "log", str(fr), "1", "--game", "volley"],
                       cwd=root, env=env, capture_output=True, text=True, timeout=60)
    pts, sts, score = [], [], ""
    prev = None
    for line in p.stdout.splitlines():
        q = line.split()
        if len(q) < 2:
            continue
        cf = int(q[0])
        bb = [int(q[1][i:i + 2], 16) for i in range(0, 88, 2)]
        s1, s2, st, wwin = bb[6], bb[7], bb[8], bb[41]
        if prev and (s1, s2) != (prev[0], prev[1]):
            pts.append((cf, s1, s2))
        if prev and st != prev[2]:
            sts.append((cf, st, wwin, s1, s2))
        prev = (s1, s2, st)
        score = "%d-%d" % (s1, s2)
    return pts, sts, score


try:
    cfgs = json.load(sys.stdin)
    for c in cfgs:
        patch(c)
        try:
            pts, sts, score = run()
        except Exception as e:
            print("react=%s ... FAILED %s" % (c["react"], e), flush=True)
            continue
        who = "".join("P" if p[1] > p[2] else "C" for p in pts)
        print("react=%3d step=%d err=%-14s aims=%-14s per=%d | %2d pts %-12s | %s | %s | %s" % (
            c["react"], c["step"], "".join("%d," % (v - 256 if v > 128 else v) for v in c["err"]).rstrip(","),
            ",".join(str(v) for v in c["aims"]), c["period"], len(pts), who, score,
            " ".join(str(p[0]) for p in pts[:14]),
            " ".join("ST%d@%d" % (s[1], s[0]) for s in sts)))
finally:
    open(asm, "w").write(orig_asm)
    open(bots, "w").write(orig_bots)
