# BLOOD-8 — a fantasy console written in Blood

**BLOOD-8** is a complete fantasy console — 8-bit CPU, PPU, APU, two-pass assembler and
emulator — implemented inside one [Blood](https://github.com/anomalyco/blood) project, with
three real game cartridges written in BLOOD-8 assembly and embedded as 16 KB ROM images:
**BRICKFALL** (brick-breaker), **SERPENT** (snake) and **VOLLEY** (Pong against the console).
Each film below is the console's own video and audio output, captured at 60 Hz, wrapped in a
192 × 144 bezel and upscaled ×5 to 960 × 720.

![BLOOD-8 running BRICKFALL](media/blood8-film.gif)

▶ **[Watch the BRICKFALL film (60 s, MP4, 960×720, 24 fps, with chiptune soundtrack)](media/blood8-film.mp4)**

| cartridge | genre | source | ROM (16 KB) | 60 s film |
|---|---|---|---|---|
| BRICKFALL | brick-breaker, 40 bricks, 3 lives, 2 levels | `tools/cart.asm` | [brickfall.rom](brickfall.rom) — 6,369 bytes used | [blood8-film.mp4](media/blood8-film.mp4) |
| SERPENT | snake on a walled 20 × 15 board, speed-ups | `tools/serpent.asm` | [serpent.rom](serpent.rom) — 6,147 bytes used | [blood8-serpent-film.mp4](media/blood8-serpent-film.mp4) |
| VOLLEY | Pong vs CPU, first to 7 | `tools/volley.asm` | [volley.rom](volley.rom) — 6,147 bytes used | [blood8-volley-film.mp4](media/blood8-volley-film.mp4) |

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
| 240 | 4.0 s | bot presses A; first serve launches at cf 285 |
| 240–3231 | 4.0–53.9 s | 11 points, nearly alternating: 0-1, 0-2, 1-2, 1-3, 2-3, 2-4, 3-4, 3-5, 3-6, 4-6, 4-7 |
| 3231 | 53.9 s | CPU takes the match → `CPU WINS` / `SCORE 4 - 7` / `PRESS A` |
| 3471 | 57.9 s | bot presses A (after the 90-frame minimum) → title |
| 3711 | 61.9 s | (just past the film) the next match begins |

## What's inside

| part | file(s) | what it does |
|---|---|---|
| CPU | `isa.blood`, `cpu.blood` | 8-bit, 54 opcodes; 4 KB RAM (`$0000–$0FFF`), memory-mapped IO (`$2000–$22FF`), 16 KB ROM at `$4000`; A/X/Y/SP/P, PC; immediate, absolute, abs,X, (zp),Y, relative; JSR/RTS, PHA/PLA stack |
| Assembler | `asm.blood` | two-pass: labels, `NAME = expr`, `.org`, `.byte`, `.word`, `.asciiz 'TEXT'`, `#expr`, `expr,X`, `(zp),Y`, `<label` / `>label`, `+` / `−` expressions, branch-range checks, error reporting |
| PPU | `ppu.blood` | 160 × 120, 4 colours (navy / coral / gold / mint), 8 × 8 2bpp tiles, 20 × 15 tilemap, 32 sprites (flip H/V, colour 0 transparent), odd-scanline shading ×216/255 |
| APU | `ppu.blood` | 4 channels: two pulse (duty + volume), triangle bass, 15-bit LFSR noise; 800 samples per console frame at 48 kHz; envelopes reset on note change |
| Bezel / capture | `ppu.blood`, `main.blood` | 192 × 144 panel (`BLOOD-8`, `4 COLOURS`, `CARTRIDGE  <game>`, `60 HZ`, LED), PNG frames, 48 kHz mono WAV, master chain (gain 0.30, cubic soft clip, fades) |
| Cartridges | `tools/cart.asm`, `tools/serpent.asm`, `tools/volley.asm` → `cart.blood`, `serpent.blood`, `volley.blood` | 1,301 / 1,072 / 1,138 lines of BLOOD-8 assembly: title screens, game logic, tilemap + sprite drawing, HUD digits, 3-channel music sequencers (lead, bass, drums) + CH2 sound effects |
| Bots | `bots.blood` | read the tilemap/OAM off the PPU and write the joypad byte: paddle tracking, BFS path-finding snake, aim-cycle Pong player |
| Art | `tools/gen_tiles.py`, `tools/gen_tiles_more.py` | procedurally drawn 8 × 8 tiles → `tools/tiles_inc.txt` (73 brickfall), `tools/tiles_serpent.txt` (69), `tools/tiles_volley.txt` (70); preview PNGs next to them |

Each `.rom` is a raw memory image (no header/mapper): file offset `0x0000` = code at
`$4000`, `0x1000` = tiles at `$5000`, `0x1600` = strings at `$5600`, `0x1700` = music tables
at `$5700`. They are real binaries of machine code — for a CPU that only exists inside this
Blood program. The film runs assemble the same sources in memory at startup; the `.rom` files
are exports of those identical 16 KB array (`rom` mode below). All three cartridges share the
same layout and the same 16 KB ROM window.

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

## Not playable (yet)

BLOOD-8 is a headless renderer: there is no window and no keyboard input loop — the joypad
byte is written by the bot, so the output is a video, not an interactive game. A real-time
input mode (or a windowed front end) would be a different build.

## Run

Requires [Blood](https://github.com/anomalyco/blood) 0.0.22 (`blood` on `PATH`), and `ffmpeg`
only for encoding/muxing. `pkg/image` and `pkg/audio` (with `caps: [.Fs]`) are resolved from
`package.blood` / `package.lock`. Every mode takes a trailing `--game brickfall|serpent|volley`
(default `brickfall`).

```sh
blood check
blood test                                                          # 10 tests

blood run blood8.main -- rom brickfall.rom                          # 16 KB ROM, 6369 bytes used
blood run blood8.main -- rom serpent.rom --game serpent             # 6147 bytes used
blood run blood8.main -- rom volley.rom --game volley               # 6147 bytes used
blood run blood8.main -- wav media/blood8-music.wav                 # 60.0 s, 5,760,044 bytes
blood run blood8.main -- wav /tmp/volley.wav --game volley          # the same synth, VOLLEY score

blood run blood8.main -- frame out.png 600 --game serpent           # one film frame (0..1439)
blood run blood8.main -- frames frames 0 1440                       # all BRICKFALL PNG frames
blood run blood8.main -- frames frames_serpent 0 1440 --game serpent
blood run blood8.main -- frames frames_volley 0 1440 --game volley

blood run blood8.main -- map 900 --game volley                      # tilemap + zero page at console frame 900
blood run blood8.main -- log 3600 1 --game volley > vlog.txt        # fast: zp hex per frame
python3 tools/timeline.py 90                                        # BRICKFALL score/brick/stall sampler
python3 tools/analyze_volley.py < vlog.txt                          # VOLLEY point / state timeline
python3 tools/sweep_volley.py 3600 < configs.json                   # VOLLEY AI tuning harness

# regenerate the cartridges after editing tools/*.asm (and tiles after gen_tiles*.py):
python3 tools/gen_tiles.py && python3 tools/build_cart.py
python3 tools/gen_tiles_more.py
python3 tools/build_cart.py serpent
python3 tools/build_cart.py volley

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

The SERPENT and VOLLEY films are encoded the same way from `frames_serpent/` and
`frames_volley/` with `/tmp/serpent.wav` / `/tmp/volley.wav` (`-crf 18 -b:a 160k`).

## Tweak points

- Console constants in `main.blood`: `FILM_FRAMES = 1440`, `CON_FRAMES = 3600`,
  `NSAMP = 2880000`; master chain in `master()` (gain `0.30`, cubic soft clip, 30 ms fade in,
  0.7 s fade out). Game selection: `is_game` / `source_for` / `title_for` / `bot_for`.
- Bezel: `compose_frame()` in `ppu.blood` (192 × 144, labels, coral LED, cartridge name
  passed in); colours in `game_col()`.
- Bots: `bots.blood` — A-press cadence (240 frames, 4 on), brickfall aim cycle
  `(cf / 70) % 3` → aims `4 / -2 / -7`, volley aim cycle `(cf / 45) % 4` →
  aims `10 / -3 / 0 / 14`, serpent BFS over tilemap cells.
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
  and restores them afterwards.

## Repo layout

```
isa.blood  cpu.blood  ppu.blood  asm.blood  main.blood   console + emulator + film modes
bots.blood                                                bots for all three cartridges
cart.blood  serpent.blood  volley.blood                   generated BLOOD-8 assembly sources
package.blood  package.lock                               Blood package manifest / lockfile
brickfall.rom  serpent.rom  volley.rom                    exported 16 KB ROM images
tools/cart.asm  tools/serpent.asm  tools/volley.asm       cartridges in BLOOD-8 assembly
tools/gen_tiles.py  tools/tiles_inc.txt  tools/tiles_preview.png
tools/gen_tiles_more.py  tools/tiles_serpent.txt  tools/tiles_volley.txt  tools/tiles_*_preview.png
tools/build_cart.py                                       <cart>.asm + tiles -> <cart>.blood
tools/timeline.py  tools/analyze_volley.py  tools/sweep_volley.py
media/                                                    three films, GIF, stills, soundtrack WAV
```

Notes: Blood 0.0.22 — no `let mut` (`mut` is written at call sites only); `$` in Blood strings
is escaped as `$$`; `pkg/audio` needs `caps: [.Fs]`; `frames*/` and `.blood/` are build
artifacts and are git-ignored.
