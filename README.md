# BLOOD-8 — a fantasy console written in Blood

**BLOOD-8** is a complete fantasy console — 8-bit CPU, PPU, APU, two-pass assembler and
emulator — implemented inside one [Blood](https://github.com/anomalyco/blood) project, with
a real brick-breaker cartridge, **BRICKFALL**, written in BLOOD-8 assembly and embedded as a
16 KB ROM image. The film below is the console's own video and audio output, captured at
60 Hz, wrapped in a 192 × 144 bezel and upscaled ×5 to 960 × 720.

![BLOOD-8 running BRICKFALL](media/blood8-film.gif)

▶ **[Watch the 60 s film (MP4, 960×720, 24 fps, with chiptune soundtrack)](media/blood8-film.mp4)**

| | |
|---|---|
| ![title](media/blood8-still-title.png) | ![level 1](media/blood8-still-play.png) |
| ![level 2](media/blood8-still-level2.png) | [brickfall.rom](brickfall.rom) — 16 KB, 6,369 bytes used |

Everything on screen and in the soundtrack is produced by the emulator executing the ROM:
the CPU decodes machine code, the PPU rasterizes VRAM/OAM, the APU synthesizes 800 samples
per 60 Hz frame, and a bot reads the ball's sprite position off the PPU to work the joypad.
ffmpeg is used only to upscale the PNG frames and mux the WAV.

## What's inside

| part | file(s) | what it does |
|---|---|---|
| CPU | `isa.blood`, `cpu.blood` | 8-bit, 54 opcodes; 4 KB RAM (`$0000–$0FFF`), memory-mapped IO (`$2000–$22FF`), 16 KB ROM at `$4000`; A/X/Y/SP/P, PC; immediate, absolute, abs,X, (zp),Y, relative; JSR/RTS, PHA/PLA stack |
| Assembler | `asm.blood` | two-pass: labels, `NAME = expr`, `.org`, `.byte`, `.word`, `.asciiz 'TEXT'`, `#expr`, `expr,X`, `(zp),Y`, `<label` / `>label`, `+` / `−` expressions, branch-range checks, error reporting |
| PPU | `ppu.blood` | 160 × 120, 4 colours (navy / coral / gold / mint), 8 × 8 2bpp tiles, 20 × 15 tilemap, 32 sprites (flip H/V, colour 0 transparent), odd-scanline shading ×216/255 |
| APU | `ppu.blood` | 4 channels: two pulse (duty + volume), triangle bass, 15-bit LFSR noise; 800 samples per console frame at 48 kHz; envelopes reset on note change |
| Bezel / capture | `ppu.blood`, `main.blood` | 192 × 144 panel (`BLOOD-8`, `4 COLOURS`, `CARTRIDGE  BRICKFALL`, `60 HZ`, LED), PNG frames, 48 kHz mono WAV, master chain (gain 0.30, cubic soft clip, fades) |
| Cartridge | `tools/cart.asm` → `cart.blood` | 1,373 lines of BLOOD-8 assembly: title screen, paddle/ball physics, bricks, BCD score, lives, level progression, 3-channel music sequencer (lead, bass, drums) + CH2 sound effects |
| Art | `tools/gen_tiles.py` | 73 procedurally drawn tiles (bricks, paddle, ball, digits, gold and mint alphabets, life icon) → `tools/tiles_inc.txt` |

`brickfall.rom` is a raw memory image (no header/mapper): file offset `0x0000` = code at
`$4000`, `0x1000` = tiles at `$5000`, `0x1600` = strings at `$5600`, `0x1700` = music tables
at `$5700`. It is a real binary of machine code — for a CPU that only exists inside this
Blood program. The film run assembles the same source in memory at startup; the `.rom` file
is an export of that identical 16 KB array (`rom` mode below).

## The film — 60 s, 1,440 frames at 24 fps

Film frame `fi` samples console frame `cf = fi * 5 / 2 + 1` (60 Hz console → 24 fps film).

| console frame | film time | event |
|---|---|---|
| 0–239 | 0–4.0 s | title: `BLOOD-8`, `BRICKFALL`, `4 KB RAM  4 COLOURS`, `ATTRACT MODE`, blinking `PRESS A` |
| 240 | 4.0 s | bot presses A, level 1 serves |
| 240–~2500 | 4.0–41.7 s | level 1: 40 bricks, score 0000 → 0400, 3 lives kept |
| ~2500–2560 | 41.7–42.7 s | clear jingle, +100 bonus → 0500 |
| ~2610–3600 | 43.5–60.0 s | level 2 (alternate brick colours): score rises to 0810, 9 bricks left at the end |

Max time between brick hits during play: 3.0 s (serve and level-start pauses).

### The player is a bot

`bot_input()` in `ppu.blood` reads the ball sprite off the PPU every frame. While the ball is
hidden it counts frames and presses A for 4 frames every 240 (this starts the game from the
title and dismisses GAME OVER). Otherwise it steers the paddle to catch the ball at one of
three safe offsets, cycling `(cf / 70) % 3` → aims `4 / -2 / -7`, i.e. ball offset 4, 10 or 15
from the paddle's left edge.

- Left edge (offset < 6) returns the ball at horizontal speed −2; right edge (≥ 11) at +2.
- Flat centre (6–10) slows horizontal speed to ±1, keeping direction.

That centre rule was the fix for the best bug of the build: with the ball always moving at
±2 px/frame it could settle into a closed 45° billiard orbit that missed the last few bricks
forever. Switching between speed 1 and 2 changes the ball's diagonal lattice, so orbits break.

### Not playable (yet)

BLOOD-8 is a headless renderer: there is no window and no keyboard input loop — the joypad
byte is written by the bot, so the output is a video, not an interactive game. A real-time
input mode (or a windowed front end) would be a different build.

## Run

Requires [Blood](https://github.com/anomalyco/blood) 0.0.22 (`blood` on `PATH`), and `ffmpeg`
only for encoding/muxing. `pkg/image` and `pkg/audio` (with `caps: [.Fs]`) are resolved from
`package.blood` / `package.lock`.

```sh
blood check
blood test                                                          # 8 tests
blood run blood8.main -- rom brickfall.rom                          # 16 KB ROM, 6369 bytes used
blood run blood8.main -- wav media/blood8-music.wav                 # 60.0 s, 5,760,044 bytes
blood run blood8.main -- frame out.png 600                          # one film frame (0..1439)
blood run blood8.main -- frames frames 0 1440                       # all PNG frames
blood run blood8.main -- map 900                                    # tilemap + vars at console frame 900
python3 tools/timeline.py 90                                        # score/brick/stall sampler

# regenerate the cartridge after editing tools/cart.asm (tiles via gen_tiles.py):
python3 tools/gen_tiles.py && python3 tools/build_cart.py

# parallel workers (whole film in ~50 s):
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

## Tweak points

- Console constants in `main.blood`: `FILM_FRAMES = 1440`, `CON_FRAMES = 3600`,
  `NSAMP = 2880000`; master chain in `master()` (gain `0.30`, cubic soft clip, 30 ms fade in,
  0.7 s fade out).
- Bezel: `compose_frame()` in `ppu.blood` (192 × 144, labels, coral LED); colours in
  `game_col()`.
- Bot: `bot_input()` in `ppu.blood` — A-press cadence (240 frames), aim cycle
  `(cf / 70) % 3` → aims `4 / -2 / -7` (catch zones 4 / 10 / 15, see "The player is a bot").
- Game: `tools/cart.asm` — `PADDLE_BOUNCE` (zone thresholds 6 and 11, speeds ±2 / ±1),
  paddle speed 3 px/frame, serve timers, brick layout in `BUILD_BRICKS` (5 rows × 8 pairs,
  rows 2–6, cols 2–17), music tables at `$5700` (`LEAD_N/D`, `BASS_N/D`, `DRUM_N/D`),
  tile art in `tools/gen_tiles.py`.

## Repo layout

```
isa.blood  cpu.blood  ppu.blood  asm.blood  main.blood   console + emulator + film modes
cart.blood                                               generated BLOOD-8 assembly source
package.blood  package.lock                              Blood package manifest / lockfile
brickfall.rom                                            exported 16 KB ROM image
tools/cart.asm                                           BRICKFALL in BLOOD-8 assembly
tools/gen_tiles.py  tools/tiles_inc.txt  tools/tiles_preview.png
tools/build_cart.py                                      cart.asm -> cart.blood (for Blood strings)
tools/timeline.py                                        samples map/vars across the film
media/                                                   film, GIF, stills, soundtrack WAV
```

Notes: Blood 0.0.22 — no `let mut` (`mut` is written at call sites only); `$` in Blood strings
is escaped as `$$`; `pkg/audio` needs `caps: [.Fs]`; `frames/` and `.blood/` are build
artifacts and are git-ignored.
