# BLOOD-8 — a fantasy console written in Blood

**BLOOD-8** is a complete fantasy console — 8-bit CPU, PPU, APU, two-pass assembler and
emulator — implemented inside one [Blood](https://github.com/anomalyco/blood) project, with
six real game cartridges written in BLOOD-8 assembly and embedded as 16 KB ROM images:
**BRICKFALL** (brick-breaker), **SERPENT** (snake), **VOLLEY** (Pong against the console),
**GALAX** (space-invaders shooter), **HOPPER** (Frogger-style lane hopper) and
**COMMANDO** (side-scrolling run-and-gun).
Each film below is the console's own video and audio output, captured at 60 Hz, wrapped in a
192 × 144 bezel and upscaled ×5 to 960 × 720.

![BLOOD-8 running BRICKFALL](media/blood8-film.gif)

▶ **[Watch the BRICKFALL film (60 s, MP4, 960×720, 24 fps, with chiptune soundtrack)](media/blood8-film.mp4)**

| cartridge | genre | source | ROM (16 KB) | 60 s film |
|---|---|---|---|---|
| BRICKFALL | brick-breaker, 40 bricks, 3 lives, 2 levels | `tools/cart.asm` | [brickfall.rom](brickfall.rom) — 6,369 bytes used | [blood8-film.mp4](media/blood8-film.mp4) |
| SERPENT | snake on a walled 20 × 15 board, speed-ups | `tools/serpent.asm` | [serpent.rom](serpent.rom) — 6,147 bytes used | [blood8-serpent-film.mp4](media/blood8-serpent-film.mp4) |
| VOLLEY | Pong vs CPU, first to 7 | `tools/volley.asm` | [volley.rom](volley.rom) — 6,147 bytes used | [blood8-volley-film.mp4](media/blood8-volley-film.mp4) |
| GALAX | space-invaders: 9 escalating waves, 32 aliens, bombs, 3 lives | `tools/galax.asm` | [galax.rom](galax.rom) — 6,147 bytes used | [blood8-galax-film.mp4](media/blood8-galax-film.mp4) |
| HOPPER | Frogger-style hopper: 5 road lanes, 10 cars, 3 lives | `tools/hopper.asm` | [hopper.rom](hopper.rom) — 6,147 bytes used | [blood8-hopper-film.mp4](media/blood8-hopper-film.mp4) |
| COMMANDO | side-scrolling run-and-gun: 250-column stage, 5 pits, 21 platforms, 45 enemies, 3 lives | `tools/commando.asm` | [commando.rom](commando.rom) — 14,132 bytes used | [blood8-commando-film.mp4](media/blood8-commando-film.mp4) |

Everything on screen and in the soundtrack is produced by the emulator executing the ROM:
the CPU decodes machine code, the PPU rasterizes VRAM/OAM, the APU synthesizes 800 samples
per 60 Hz frame, and a bot reads the screen off the PPU to work the joypad. ffmpeg is used
only to upscale the PNG frames and mux the WAV.

## BRICKFALL — the 60 s film

| | |
|---|---|
| ![title](media/blood8-still-title.png) | ![level 1](media/blood8-still-play.png) |
| ![level 2](media/blood8-still-level2.png) | **▶ [blood8-film.mp4](media/blood8-film.mp4)** |

Film frame `fi` samples console frame `cf = fi * 5 / 2 + 1` (60 Hz console → 24 fps film).

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `BRICKFALL`, `4 KB RAM  4 COLOURS`, `ATTRACT MODE`, blinking `PRESS A` |
| 240 | 4.0 s | bot presses A, level 1 serves |
| 240–~2500 | 4.0–41.7 s | level 1: 40 bricks, score 0000 → 0400, 3 lives kept |
| ~2500–2560 | 41.7–42.7 s | clear jingle, +100 bonus → 0500 |
| ~2610–3600 | 43.5–60.0 s | level 2 (alternate brick colours): score rises to 0810, 9 bricks left at the end |

Max time between brick hits during play: 3.0 s (serve and level-start pauses).

## SERPENT — the 60 s film

▶ **[Watch the SERPENT film (60 s, MP4, 960×720, 24 fps)](media/blood8-serpent-film.mp4)**

| | | |
|---|---|---|
| ![serpent title](media/blood8-serpent-still-title.png) | ![serpent play](media/blood8-serpent-still-play.png) | ![serpent game over](media/blood8-serpent-still-gameover.png) |

Snake on a 20 × 15 tilemap framed by a wall border. The snake is drawn directly on the
tilemap (tile 2 body, tile 3 head, tile 4 apple, tile 1 wall) and lives in a 128-cell ring
buffer in RAM (`$0300` x, `$0380` y). Every apple is worth 10 points, grows the snake by one
segment and drops the move timer — frames per cell — from 7 to 6, 5, 4 and 3 at 3, 6, 9 and
12 apples. Apples spawn on free cells from a 15-bit LFSR seeded per game, so each run is
deterministic. The title screen's mint bar decoration deliberately reuses only the body
tile, never the head or apple tile, so the bot cannot mistake it for a game in progress.

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `SERPENT`, blinking `PRESS A`, `ATTRACT MODE` |
| 240 | 4.0 s | bot presses A, snake starts at length 3, timer 7 frames/cell |
| 256–780 | 4.3–13.0 s | 12 apples: speed-up at apple 3 (cf 352), 6 (cf 516), 9 (cf 648), 12 (cf 780) → timer 7/6/5/4/3 |
| 780–1844 | 13.0–30.7 s | long snake winds around the board: 44 apples, 47 segments, score 0440 |
| 1844 | 30.7 s | the bot runs out of room and the snake crashes → GAME OVER screen |
| 1844–2083 | 30.7–34.7 s | `GAME OVER` / `SCORE 0440` / `APPLES 44` / `PRESS A` |
| 2084–2323 | 34.7–38.7 s | title again |
| 2324–3600 | 38.7–60.0 s | second run (same LFSR apple sequence): 35 apples, 38 segments, score 0350 at the end |

## VOLLEY — the 60 s film

▶ **[Watch the VOLLEY film (60 s, MP4, 960×720, 24 fps)](media/blood8-volley-film.mp4)**

| | | |
|---|---|---|
| ![volley title](media/blood8-volley-still-title.png) | ![volley rally](media/blood8-volley-still-rally.png) | ![volley cpu wins](media/blood8-volley-still-win.png) |

Pong on a framed court: rails along rows 1 and 14, a net down column 10, paddles 16 px tall
(two 8 × 8 sprites each) and a ball that bounces off the rails, the paddle ends and the top
and bottom walls. Where the ball meets the paddle picks the return angle: `BY − padY` ≤ 0 →
VY −2, 1–3 → −1, 4–6 → +1, ≥ 7 → +2. The player's paddle moves 3 px a frame, the CPU's
1 px a frame. First to 7 points; a point is followed by a 45-frame serve pause and the serve
alternates sides.

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `VOLLEY`, `FIRST TO 7`, blinking `PRESS A`, `ATTRACT MODE` |
| 239 | 4.0 s | bot presses A; first serve launches at cf 285 |
| 239–3600 | 4.0–60.0 s | 8 points in the film: 0-1 (cf 688), 0-2 (893), 1-2 (1159), 1-3 (1425), 2-3 (1691), 2-4 (1957), 3-4 (2711), 3-5 (2855); the rally from cf 1957 to 2711 lasts 12.5 s; at the film's end the score is 3-5 with the ball in play |
| 3609 | 60.2 s | (just past the film) 4-5 |
| 3958 | 66.0 s | 4-7 → CPU takes the match: `CPU WINS` / `SCORE 4 - 7` / `PRESS A` (the win still above is film frame 1595 = cf 3987) |
| 4198 | 70.0 s | bot presses A (after the 90-frame minimum) → title |
| 4438 | 74.0 s | the next match begins |

## GALAX — the 60 s film

▶ **[Watch the GALAX film (60 s, MP4, 960×720, 24 fps)](media/blood8-galax-film.mp4)**

| | | | |
|---|---|---|---|
| ![galax title](media/blood8-galax-still-title.png) | ![galax play](media/blood8-galax-still-play.png) | ![galax wave 2 banner](media/blood8-galax-still-wave2.png) | ![galax wave 3](media/blood8-galax-still-wave3.png) |

Space-invaders on the 20 × 15 tilemap: 8 columns × 4 rows of 8 × 8 tile aliens (tiles 1/2,
animated by an `ANIM` counter, one byte per alien in the RAM mask at `$0300`). The formation
steps sideways every `MRCH` frames and bounces off the edges, dropping one row on every second
bounce; it wins when the bottom row reaches row 10. The player ship is two sprites (0 and 1,
16 × 8 px) moving 2 px a frame within x 4–144, with one bullet sprite (4) on a 14-frame cooldown
and three bombs (sprites 5–7) dropped from a bottom-up scan of the remaining aliens, chosen by
the low bits of an 8-bit LFSR (`$A5`, polynomial `$B4`). Aliens on rows 9+ never fire. Each
wave is faster (nine tuning sets, then clamped at the hardest): `MRCH_T` 28 → 10 frames
per formation step, `FIREV_T` 80 → 30 frames between bomb drops, `BSPD_T` 2 → 3 px per bomb frame. A hit costs a life and 44 frames of blinking
invulnerability; 3 lives. Points: 30 / 20 / 10 / 10 by alien row.

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `GALAX`, blinking `PRESS A`, `ATTRACT MODE` |
| 239–339 | 4.0–5.7 s | `WAVE 1` / `GET READY` banner (100 frames) |
| 339–1359 | 5.7–22.7 s | wave 1: 32 aliens shot, score 0000 → 0560, 3 lives kept |
| 1359–1459 | 22.7–24.3 s | `WAVE 2` / `GET READY` banner |
| 1459–2537 | 24.3–42.3 s | wave 2: 32 aliens, score 0560 → 1120, 3 lives kept |
| 2537–2637 | 42.3–44.0 s | `WAVE 3` / `GET READY` banner |
| 2637–3600 | 44.0–60.0 s | wave 3 in progress: 29 of 32 shot, score 1590, lives 3, formation down to row 8 |

## HOPPER — the 60 s film

▶ **[Watch the HOPPER film (60 s, MP4, 960×720, 24 fps)](media/blood8-hopper-film.mp4)**

| | | | |
|---|---|---|---|
| ![hopper title](media/blood8-hopper-still-title.png) | ![hopper play](media/blood8-hopper-still-play.png) | ![hopper goal pause](media/blood8-hopper-still-goal.png) | ![hopper level 9](media/blood8-hopper-still-level9.png) |

Five road rows (y = 96, 80, 64, 48, 32) between speckled grass strips, a `home` band along
row 2 and a 10-tile diorama on the title screen. Two cars per lane (tiles 4/5, 10 sprites,
x wraps at 160) run in alternating directions (right, left, right, left, right); lane speed is
`BASESPD + LEVEL − 1`, capped at 4. The runner (sprite 0, tile 6) hops one 8 px grid step at a
time: 4 frames per hop at 2 px a frame, clamped to x 12–148, y 16–104. A collision is any car
within 8 px in both axes: the runner loses a life, a 60-frame pause plays the crash effect and
resets the runner to the start row. Reaching y = 16 scores 100, raises the level (max 9, which
speeds every lane up), plays the goal jingle and pauses 30 frames. 3 lives.

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `HOPPER`, mini road diorama, blinking `PRESS A`, `ATTRACT MODE` |
| 239 | 4.0 s | bot presses A, first crossing starts |
| 323 | 5.4 s | first goal: score 0100, level 2 → lane speeds 3/2/3/2/3 |
| 412–965 | 6.9–16.1 s | goals 2–8, one level each: level 3 at cf 412 (lane speeds 4/3/4/3/4), every lane at the 4 px cap from level 4 (cf 510), level 9 (score 0800) at cf 965 |
| 965–3600 | 16.1–60.0 s | level 9: a goal every 91 frames (1.5 s) including the 30-frame pause; 36 goals in all, score 3600 at cf 3513, 3 lives kept |

## COMMANDO — the 60 s film

▶ **[Watch the COMMANDO film (60 s, MP4, 960×720, 24 fps)](media/blood8-commando-film.mp4)**

| | | | |
|---|---|---|---|
| ![commando title](media/blood8-commando-still-title.png) | ![commando run](media/blood8-commando-still-run.png) | ![commando platforms](media/blood8-commando-still-platforms.png) | ![commando fortress](media/blood8-commando-still-fortress.png) |
| ![commando mission complete](media/blood8-commando-still-complete.png) | | | |

Side-scrolling run-and-gun on a 250-column stage: six ground stretches separated by five pits,
21 one-way platform strips on rows 10 and 8, five solid block walls and a block fortress with
a gate at the far end (cols 246–249). The stage is stored column-major in ROM at `$6900`
(14 bytes per column, rows 1–14) with an enemy spawn table (`col, type, row` triples) right
after it; the tilemap on screen is a 14 × 20 RAM shadow buffer (`$0400`) that shifts one
column left and streams the next ROM column each time the runner passes x = 96 (cam 0 → 230).
The runner (sprites 0/1, 8 × 16 px: tile 6 head, body 7/8, jump 9) runs 2 px a frame, jumps
with `VY = −4` and gravity +1 every 3 frames (26 px apex, 24 frames air, 48 px long), fires
with B on a 10-frame cooldown into three bullet slots (sprites 2–4; hold up to aim straight
up) and climbs over solid blocks (tiles 1/2/4/5 block, tile 3 is a one-way platform you can
jump through and bullets pass). Soldiers (tiles 12/13, 100 pts) walk left and stop at walls and
pit edges; gunners (tile 14, 200 pts) stand on platform strips and fire a bullet (sprites
13–16) left every 50 frames; both explode (tiles 15/16, 14 frames). Touching an enemy or
bullet costs a life (3), a 45-frame pause hides the runner and respawns it on the ground row,
with 60 frames of invulnerability. `MISSION COMPLETE` pays a 500-pt bonus when cam 230 and the
runner reaches x ≥ 100; the HUD shows score and lives on row 0.

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `COMMANDO`, ground diorama with trees and block, blinking `PRESS A`, `ATTRACT MODE` |
| 239 | 4.0 s | bot presses A, run 1 starts at column 0 |
| 239–1427 | 4.0–23.8 s | run 1: 38 of 45 enemies shot (all 27 soldiers + 11 gunners), score 0000 → 4900, cam 0 → 230, 3 lives kept |
| 1427 | 23.8 s | `MISSION COMPLETE`, +500 → score 5400 (the complete still is film frame 574 = cf 1435) |
| 1427–1667 | 23.8–27.8 s | `MISSION COMPLETE` / `SCORE 5400` / `PRESS A` (240 hidden frames) |
| 1667–1907 | 27.8–31.8 s | title again |
| 1907–3095 | 31.8–51.6 s | run 2: identical clear (deterministic), score 5400 |
| 3095–3335 | 51.6–55.6 s | `MISSION COMPLETE` / `SCORE 5400` / `PRESS A` |
| 3335–3575 | 55.6–59.6 s | title again |
| 3575–3600 | 59.6–60.0 s | run 3 starts: first soldier down at cf 3595 (score 0100) |

## What's inside

| part | file(s) | what it does |
|---|---|---|
| CPU | `isa.blood`, `cpu.blood` | 8-bit, 54 opcodes; 4 KB RAM (`$0000–$0FFF`), memory-mapped IO (`$2000–$22FF`), 16 KB ROM at `$4000`; A/X/Y/SP/P, PC; immediate, absolute, abs,X, (zp),Y, relative; JSR/RTS, PHA/PLA stack |
| Assembler | `asm.blood` | two-pass: labels, `NAME = expr`, `.org`, `.byte`, `.word`, `.asciiz 'TEXT'`, `#expr`, `expr,X`, `(zp),Y`, `<label` / `>label`, `+` / `−` expressions, branch-range checks (with line numbers), error reporting; rejects addressing modes the ISA lacks (`expr,Y`, `,X` or `(zp),Y` outside LDA/STA, non-immediate ORA/EOR/CPX/CPY) instead of silently dropping them; a second-pass ROM claim map rejects any byte claimed twice (`.org` over used bytes, error `ROM overlap at ...`) |
| PPU | `ppu.blood` | 160 × 120, 4 colours (navy / coral / gold / mint), 8 × 8 2bpp tiles, 20 × 15 tilemap, 32 sprites (flip H/V, colour 0 transparent), odd-scanline shading ×216/255 |
| APU | `ppu.blood` | 4 channels: two pulse (duty + volume), triangle bass, 15-bit LFSR noise; 800 samples per console frame at 48 kHz; envelopes reset on note change |
| Bezel / capture | `ppu.blood`, `main.blood` | 192 × 144 panel (`BLOOD-8`, `4 COLOURS`, `CARTRIDGE  <game>`, `60 HZ`, LED), PNG frames, 48 kHz mono WAV, master chain (gain 0.30, cubic soft clip, fades) |
| Cartridges | `tools/cart.asm`, `tools/serpent.asm`, `tools/volley.asm`, `tools/galax.asm`, `tools/hopper.asm`, `tools/commando.asm` → `cart.blood`, `serpent.blood`, `volley.blood`, `galax.blood`, `hopper.blood`, `commando.blood` | 1,301 / 1,072 / 1,138 / 1,540 / 1,218 / 2,403 lines of BLOOD-8 assembly: title screens, game logic, tilemap + sprite drawing (COMMANDO adds a scrolling shadow map and a ROM stage), HUD digits, 3-channel music sequencers (lead, bass, drums) + sound effects |
| Bots | `bots.blood` | read the tilemap/OAM off the PPU and write the joypad byte: paddle tracking, BFS path-finding snake, aim-cycle Pong player, formation-hunting GALAX gunner, lane-predicting HOPPER crosser, wall/pit-jumping COMMANDO gunner |
| Art | `tools/gen_tiles.py`, `tools/gen_tiles_more.py`, `tools/gen_tiles_arcade.py` | procedurally drawn 8 × 8 tiles → `tools/tiles_inc.txt` (73 brickfall), `tools/tiles_serpent.txt` (69), `tools/tiles_volley.txt` (70), `tools/tiles_galax.txt` (73), `tools/tiles_hopper.txt` (71), `tools/tiles_commando.txt` (82); preview PNGs next to them |

Each `.rom` is a raw memory image (no header/mapper) in the same 16 KB ROM window at `$4000`.
BRICKFALL, SERPENT, VOLLEY, GALAX and HOPPER use file offset `0x0000` = code at `$4000`,
`0x1000` = tiles at `$5000`, `0x1600` = strings at `$5600`, `0x1700` = music tables at `$5700`.
COMMANDO is bigger (up to 8 KB of code room plus a 3,500-byte stage), so its data sits higher:
code at `$4000`, tiles at `$6000` (offset `0x2000`), strings at `$6600`, music at `$6700`,
stage at `$6900` followed by the spawn table. They are real binaries of machine code — for a
CPU that only exists inside this Blood program. The film runs assemble the same sources in
memory at startup; the `.rom` files are exports of those identical 16 KB array (`rom` mode
below). The assembler's overlap guard keeps code and data from sharing a byte.

## The player is a bot

`bot_input(bot, cf, vram, mut bs)` in `bots.blood` reads the PPU every frame. While the game
is not in play (the cartridges hide their sprites on title and end screens) it counts hidden
frames and presses A for 4 frames every 240 — this starts the game from the title and
dismisses the GAME OVER / win screens. Otherwise it works the joypad:

- **BRICKFALL** — tracks the ball sprite (sprite 2) with the paddle (sprite 0) and picks the
  catch zone from a 3-phase aim cycle `(cf / 70) % 3` → aims `4 / -2 / -7`, i.e. ball offset
  4, 10 or 15 from the paddle's left edge. Left edge (offset < 6) returns the ball at
  horizontal speed −2; right edge (≥ 11) at +2; flat centre (6–10) slows horizontal speed to
  ±1, keeping direction. That centre rule was the fix for the best bug of the build: with the
  ball always moving at ±2 px/frame it could settle into a closed 45° billiard orbit that
  missed the last few bricks forever. Switching between speed 1 and 2 changes the ball's
  diagonal lattice, so orbits break.
- **SERPENT** — scans the tilemap for the head (tile 3) and the apple (tile 4), remembers
  which way the head moved last, and runs a breadth-first search to the apple over free cells
  only (blank and apple; walls and its own body are blocked) from the three legal headings.
  The shortest path wins, ties go to the current heading, and reversing is never offered.
  When the board fills up and every path is blocked, the snake dies — at 44 apples.
- **VOLLEY** — the ball is sprite 4 (`OAM $1210..`), the left paddle sprites 0+1
  (`OAM $1200..`). It tracks the ball's y with a 4-phase aim offset, period 45 frames:
  `+10` catches on the top edge (VY −2), `-3` on the bottom edge (VY +2), `0` at the centre
  (VY +1) and `+14` swings too low and lets the ball past — one designed miss in four rallies
  to keep the CPU on the scoreboard. The CPU paddle in `tools/volley.asm` is the other half of
  the balance: it drifts to centre while the ball is on the player's side and, once the ball
  passes `AI_REACT` (`BX ≥ 96`), chases the ball's current y at `AI_STEP = 1` px a frame. A
  steep ball moves 2 px a frame vertically, so the CPU can be outrun; the `AIERR` table at
  `$5600` (`-10, 0, +10, 0`, indexed by `(frame counter >> 5) & 3`) shifts its contact point
  so its returns vary between flat, steep up and steep down.
- **GALAX** — the ship is the pair of sprites 0+1 (x, y at `OAM $1200..`), the bullet is
  sprite 4 and the three bombs are sprites 5–7. While any bomb is in the band `y ≥ 40` and
  `shipX − 6 < bombX + 4 < shipX + 22` the bot stops shooting and dodges away from it, reversing
  at the edges (x ≥ 142 / x ≤ 6). Otherwise it scans the tilemap rows 2–12 for alien tiles 1/2,
  picks the bottom-most row and the alien column nearest the ship (`target = col * 8 − 4`, clamped
  4–144), slides toward it with the stick and holds A to fire.
- **HOPPER** — the runner is sprite 0 and the ten cars are sprites 1–10 (sprites `1 + 2·lane`
  and `2 + 2·lane` per lane). Each frame it measures the first car of every lane against its
  previous x (`bs[1]`, packed one byte per lane) to learn direction and speed into a nibble
  (`bs[2]`: bit 3 right, bits 0–2 speed), so it keeps up when a goal speeds the lanes up. It
  only decides on the 8 px grid: standing in a lane (y % 16 == 0) it always hops up to the grass
  strip; on a grass strip it looks at the lane above, predicts both cars one frame at a time for
  s = 1..9 — exactly the frames the 8 px hop overlaps that lane, both collision checks per frame
  included — wrapping x at ±160, and hops up only if neither car box (`x .. x+8`) touches the
  runner's (`px .. px+8`) on any of those frames. On grass row 3 (y = 24) it hops straight into
  the home row; at y ≤ 16 it waits out the goal pause. The window has to start at s = 1: on the
  frame the bot decides, the cart moves the cars once while the runner is still a full 8 px away
  (`|dy| = 8`, no hit), and on the next frame the runner moves 2 px into the lane and the cart
  runs `CHECK_HIT` *before* `MOVE_CARS` — so the first check inside the lane sees each car one
  step from where the bot last read it.
- **COMMANDO** — the runner is sprite 0 and sprite 1 shows the jump pose (tile 9) while
  airborne; enemies are sprites 5–12 (tiles 12/13 soldier, 14 gunner; explosion tiles 15/16 are
  ignored). Every frame it sorts visible enemies in range against the runner's body box:
  platform gunners overhead (`ey + 8 ≤ py + 2`) get up-fire while running, enemies on the
  runner's level within 56 px get a stand-and-shoot — but only if the bullet row
  (`(py + 7) / 8`) has no solid tile between muzzle and enemy; if a wall blocks the shot they
  count as far targets (fire on the move, jump the wall, shoot on landing). It holds ground
  only when no jump is needed. The terrain scan looks at the column under the leading foot
  `(px + 10) / 8`: a solid tile between rows `(py + 2) / 8` and `(py + 15) / 8` means a wall
  ahead, and both ground rows 13 and 14 empty means a pit ahead — in either case it taps A. A
  is ignored by the cart while airborne, so holding it is harmless. Mid-air it skips firing at
  ground enemies (bullets spawn at `py + 6`, above a one-tile-high soldier) and does not burn
  the 10-frame cooldown; the first grounded frame after landing fires at soldier height.

## Not playable (yet)

BLOOD-8 is a headless renderer: there is no window and no keyboard input loop — the joypad
byte is written by the bot, so the output is a video, not an interactive game. A real-time
input mode (or a windowed front end) would be a different build.

## Run

Requires [Blood](https://github.com/anomalyco/blood) 0.0.22 (`blood` on `PATH`), and `ffmpeg`
only for encoding/muxing. `pkg/image` and `pkg/audio` (with `caps: [.Fs]`) are resolved from
`package.blood` / `package.lock`. Every mode takes a trailing `--game brickfall|serpent|volley|galax|hopper|commando`
(default `brickfall`).

```sh
blood check
blood test                                                          # 15 tests

blood run blood8.main -- rom brickfall.rom                          # 16 KB ROM, 6369 bytes used
blood run blood8.main -- rom serpent.rom --game serpent             # 6147 bytes used
blood run blood8.main -- rom volley.rom --game volley               # 6147 bytes used
blood run blood8.main -- rom galax.rom --game galax                 # 6147 bytes used
blood run blood8.main -- rom hopper.rom --game hopper               # 6147 bytes used
blood run blood8.main -- rom commando.rom --game commando           # 14132 bytes used
blood run blood8.main -- wav media/blood8-music.wav                 # 60.0 s, 5,760,044 bytes
blood run blood8.main -- wav /tmp/volley.wav --game volley          # the same synth, VOLLEY score
blood run blood8.main -- wav /tmp/galax.wav --game galax
blood run blood8.main -- wav /tmp/hopper.wav --game hopper
blood run blood8.main -- wav /tmp/commando.wav --game commando

blood run blood8.main -- frame out.png 600 --game serpent           # one film frame (0..1439)
blood run blood8.main -- frames frames 0 1440                       # all BRICKFALL PNG frames
blood run blood8.main -- frames frames_serpent 0 1440 --game serpent
blood run blood8.main -- frames frames_volley 0 1440 --game volley
blood run blood8.main -- frames frames_galax 0 1440 --game galax
blood run blood8.main -- frames frames_hopper 0 1440 --game hopper
blood run blood8.main -- frames frames_commando 0 1440 --game commando

blood run blood8.main -- map 900 --game volley                      # tilemap + zero page at console frame 900 (--game commando also dumps sprites 0..16)
blood run blood8.main -- log 3600 1 --game volley > vlog.txt        # fast: 64-byte zp hex per frame
python3 tools/timeline.py 90                                        # BRICKFALL score/brick/stall sampler
python3 tools/analyze_volley.py < vlog.txt                          # VOLLEY point / state timeline
python3 tools/analyze_galax.py < glog.txt                           # GALAX wave / kill / life timeline
python3 tools/analyze_hopper.py < hlog.txt                          # HOPPER level / goal / crash timeline
python3 tools/analyze_commando.py < clog.txt                        # COMMANDO cam / score / life timeline
python3 tools/sweep_volley.py 3600 < configs.json                   # VOLLEY AI tuning harness

# regenerate the cartridges after editing tools/*.asm (and tiles after gen_tiles*.py):
python3 tools/gen_tiles.py && python3 tools/build_cart.py
python3 tools/gen_tiles_more.py
python3 tools/build_cart.py serpent
python3 tools/build_cart.py volley
python3 tools/gen_tiles_arcade.py
python3 tools/build_cart.py galax
python3 tools/build_cart.py hopper
python3 tools/gen_level_commando.py
python3 tools/build_cart.py commando

# parallel workers (a whole film in ~50 s):
blood run blood8.main -- frames frames 0 360 &
blood run blood8.main -- frames frames 360 720 &
blood run blood8.main -- frames frames 720 1080 &
blood run blood8.main -- frames frames 1080 1440 &
wait

ffmpeg -y -framerate 24 -i frames/f_%04d.png -i media/blood8-music.wav \
  -vf "scale=960:720:flags=neighbor" -c:v libx264 -pix_fmt yuv420p -crf 16 -preset slow \
  -c:a aac -b:a 192k -shortest -movflags +faststart media/blood8-film.mp4

# silent GIF preview (480x360, 10 fps, 64 colours)
ffmpeg -y -i media/blood8-film.mp4 -vf "fps=10,scale=480:360:flags=neighbor,palettegen=max_colors=64:stats_mode=diff" pal.png
ffmpeg -y -i media/blood8-film.mp4 -i pal.png \
  -lavfi "[0:v]fps=10,scale=480:360:flags=neighbor[x];[x][1:v]paletteuse=dither=none:diff_mode=rectangle" \
  -an media/blood8-film.gif
```

The SERPENT, VOLLEY, GALAX, HOPPER and COMMANDO films are encoded the same way from
`frames_serpent/`, `frames_volley/`, `frames_galax/`, `frames_hopper/` and `frames_commando/`
with `/tmp/serpent.wav`, `/tmp/volley.wav`, `/tmp/galax.wav`, `/tmp/hopper.wav` and
`/tmp/commando.wav` (`-crf 18 -b:a 160k`).

## Tweak points

- Console constants in `main.blood`: `FILM_FRAMES = 1440`, `CON_FRAMES = 3600`,
  `NSAMP = 2880000`; master chain in `master()` (gain `0.30`, cubic soft clip, 30 ms fade in,
  0.7 s fade out). Game selection: `is_game` / `source_for` / `title_for` / `bot_for`.
- Bezel: `compose_frame()` in `ppu.blood` (192 × 144, labels, coral LED, cartridge name
  passed in); colours in `game_col()`.
- Bots: `bots.blood` — A-press cadence (240 frames, 4 on), brickfall aim cycle
  `(cf / 70) % 3` → aims `4 / -2 / -7`, volley aim cycle `(cf / 45) % 4` →
  aims `10 / -3 / 0 / 14`, serpent BFS over tilemap cells, galax bomb threat band
  (`y ≥ 40`, x within −6/+22 of the ship) and alien-scan targeting, hopper lane learning
  (`bs[1]`/`bs[2]`) and clearance window `s = 1..9`, commando stand-and-shoot range (56 px)
  and bullet-row line-of-fire check.
- BRICKFALL: `tools/cart.asm` — `PADDLE_BOUNCE` (zone thresholds 6 and 11, speeds ±2 / ±1),
  paddle speed 3 px/frame, serve timers, brick layout in `BUILD_BRICKS` (5 rows × 8 pairs,
  rows 2–6, cols 2–17), music tables at `$5700` (`LEAD_N/D`, `BASS_N/D`, `DRUM_N/D`),
  tile art in `tools/gen_tiles.py`.
- SERPENT: `tools/serpent.asm` — speed-ups at apples 3/6/9/12 (labels `SS_S1`–`SS_S4`,
  `TICKR` 7→3), scoring `SCORE10`, apple spawn `SPAWN_APPLE` (LFSR at `LFSR`), ring buffer
  `SQX/SQY` at `$0300/$0380`, music at `$5700`; tile art in `tools/gen_tiles_more.py`.
- VOLLEY: `tools/volley.asm` — `AI_REACT = 96`, `AI_STEP = 1`, `AIERR` at `$5600`
  (`-10, 0, +10, 0`), `PADDLE_VY` contact zones, player speed 3 px/frame (`DO_PLAY`),
  serve pause `SERT = 45`, win at 7 (`BM_POINT1` / `BM_POINT2`), music at `$5700`;
  the sweep harness rewrites the `; tune:` lines of `volley.asm` and `bots.blood`
  and restores them afterwards. (`UPDATE_AI` now loads `AIERR,X` through LDA before adding it:
  the original `ADC AIERR,X` had no `,X` form in the ISA and was silently assembled as
  `ADC AIERR`, so the error wave was always −10 until the assembler guard and the rewrite.)
- GALAX: `tools/galax.asm` — `MRCH_T` (frames per formation step: 28, 24, 20, 17, 15, 13, 12,
  11, 10), `FIREV_T` (bomb drop interval: 80 → 30), `BSPD_T` (bomb speed 2 → 3), `BCOOL = 14`,
  `HITMR = 44`, formation drop on every 2nd edge bounce (`SWP`), bomb columns from the LFSR
  (`$A5`, polynomial `$B4`), alien mask at `$0300`, bomb x/y at `$0350`/`$0360`, music at
  `$5700`; tile art in `tools/gen_tiles_arcade.py`.
- HOPPER: `tools/hopper.asm` — `DIRS` / `BASESPD` / `CARX0` lane tables, `SET_SPEEDS`
  (`base + level − 1`, capped at 4, so every lane hits 4 px/frame from level 4), `MOVE_CARS` (per-lane two-car unrolled `abs,X`),
  `CHECK_HIT` (`|dy| < 8` and `|dx| < 8` against all ten cars; the car x is loaded with
  `LDA CARX,X` into `WD` first because SBC has no indexed form), `CRASH` (pause 60),
  `DO_GOAL` (score +100, level up to 9, pause 30), `CARX` at `$0300`, `META` at `$0310`;
  tile art in `tools/gen_tiles_arcade.py`.
- COMMANDO: `tools/commando.asm` — `START_X = 24`, `START_Y = 88`, jump `VY = −4` with
  `GCNT = 3` gravity tick, run 2 px/frame, fire cooldown 10 and bullet speed 4, 3 player
  bullets / 4 enemy bullets / 8 enemy slots, `CAM_MAX = 230`, `ENEMY_FIRE` every 50 frames
  (gunners only), `PLAYER_HIT` pause 45 then `HITMR = 60`, score increments in `PB_ADD`
  (10 / 20 tens = 100 / 200 pts) and the 50 tens (500 pts) mission bonus in `MISSION_DONE`,
  `RESPAWN` prefers ground row 13, stage shape in `tools/gen_level_commando.py`
  (`GROUNDS`, `PLATS`, `BLOCKS`, `FORT`, `GATE`, `GUNNERS`, `SOLDIERS`), music at `$6700`;
  tile art in `tools/gen_tiles_arcade.py`.

## Repo layout

```
isa.blood  cpu.blood  ppu.blood  asm.blood  main.blood   console + emulator + film modes
bots.blood                                                bots for all six cartridges
cart.blood  serpent.blood  volley.blood  galax.blood  hopper.blood  commando.blood   generated BLOOD-8 assembly sources
package.blood  package.lock                               Blood package manifest / lockfile
brickfall.rom  serpent.rom  volley.rom  galax.rom  hopper.rom  commando.rom   exported 16 KB ROM images
tools/cart.asm  tools/serpent.asm  tools/volley.asm  tools/galax.asm  tools/hopper.asm  tools/commando.asm
tools/gen_tiles.py  tools/tiles_inc.txt  tools/tiles_preview.png
tools/gen_tiles_more.py  tools/tiles_serpent.txt  tools/tiles_volley.txt  tools/tiles_*_preview.png
tools/gen_tiles_arcade.py  tools/tiles_galax.txt  tools/tiles_hopper.txt  tools/tiles_commando.txt  tools/tiles_*_preview.png
tools/gen_level_commando.py  tools/level_commando.txt  tools/entab_commando.txt   COMMANDO stage data
tools/build_cart.py                                       <cart>.asm + tiles (+ level) -> <cart>.blood
tools/timeline.py  tools/analyze_volley.py  tools/sweep_volley.py
tools/analyze_galax.py  tools/analyze_hopper.py  tools/analyze_commando.py
media/                                                    six films, GIF, stills, soundtrack WAV
```

Notes: Blood 0.0.22 — no `let mut` (`mut` is written at call sites only); `$` in Blood strings
is escaped as `$$`; `pkg/audio` needs `caps: [.Fs]`; `frames*/` and `.blood/` are build
artifacts and are git-ignored.
