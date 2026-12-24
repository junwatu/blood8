; ===========================================================================
; BRICKFALL - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; A brick-breaker: paddle on the joypad, a bouncing ball, 5 rows of bricks,
; 3 lives, score, levels (new brick pattern + faster... same speed, new colours),
; title screen, game-over screen, a 4-channel music loop and SFX on channel 2.
; ===========================================================================

; ---- memory-mapped I/O ----------------------------------------------------
PPUSX = $2000
PPUSY = $2001
PPUAL = $2002
PPUAH = $2003
PPUDW = $2004
OAMIX = $2005
OAMDT = $2006
PPUDR = $2007
SND1P = $2100
SND1C = $2101
SND2P = $2102
SND2C = $2103
SND3P = $2104
SND3C = $2105
SND4P = $2106
SND4C = $2107
JOY   = $2200

; ---- zero page ------------------------------------------------------------
VX    = $00
VY    = $01
BX    = $02
BY    = $03
PADX  = $04
BRKL  = $05
LIVES = $06
SC0   = $07
SC1   = $08
SC2   = $09
SC3   = $0A
LEVEL = $0B
T0    = $0C
T1    = $0D
T2    = $0E
T3    = $0F
SERVE = $10
SERT  = $11
ST    = $12
STMR  = $13
SCDL  = $14
TXTC  = $15
TXTR  = $16
TXTPL = $17
TXTPH = $18
PTRL  = $19
PTRH  = $1A
BVIS  = $1B
JOYV  = $1C
DIRX  = $1D
BCOL  = $1E
BROW  = $1F
CBX   = $20
CBY   = $21
M1IDX = $22
M1CNT = $23
M3IDX = $24
M3CNT = $25
M4IDX = $26
M4CNT = $27
SFXC  = $28
SFXD  = $29
PBR   = $2A
PBC   = $2B
PBN   = $2C
PBL   = $2D
PBRT  = $2E
TVAL  = $2F

; ---- tile indices ---------------------------------------------------------
T_BLANK = 0
T_BRKL  = 1
T_BRKR  = 2
T_MBRKL = 3
T_MBRKR = 4
T_PADL  = 5
T_PADR  = 6
T_BALL  = 7
T_DIG0  = 8
T_LET0  = 18
T_MLET0 = 44
T_DASH  = 70
T_EXCL  = 71
T_LIFE  = 72

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        ; hide all 32 sprites
        LDA #0
        STA OAMIX
        LDX #32
HIDE_LP:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        DEX
        BNE HIDE_LP

        ; upload 73 tiles (1168 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #73
TILE_LP:
        LDY #0
TILE_B:
        LDA (PTRL),Y
        STA PPUDW
        INY
        CPY #16
        BNE TILE_B
        LDA PTRL
        CLC
        ADC #16
        STA PTRL
        BCC TILE_NC
        INC PTRH
TILE_NC:
        DEX
        BNE TILE_LP

        JSR AUDIO_INIT
        JSR SHOW_TITLE
        LDA #0
        STA ST
        STA STMR
        STA SCDL
        LDA #1
        STA DIRX

; ===========================================================================
; MAIN LOOP - one pass per console frame
; ===========================================================================
MAINLOOP:
        WAI
        LDA JOY
        STA JOYV
        JSR AUDIO_TICK
        LDA ST
        CMP #1
        BNE MN_1
        JMP DO_PLAY
MN_1:
        CMP #0
        BNE MN_2
        JMP DO_TITLE
MN_2:
        CMP #2
        BNE MN_3
        JMP DO_OVER
MN_3:
        JMP DO_CLEAR

; ===========================================================================
; STATE 0 - TITLE
; ===========================================================================
DO_TITLE:
        INC STMR
        LDA STMR
        AND #32
        BNE TIT_HID
        LDA #7
        STA TXTC
        LDA #10
        STA TXTR
        LDA #<S_PRESS
        STA TXTPL
        LDA #>S_PRESS
        STA TXTPH
        JSR DRAW_TEXT
        JMP TIT_KEY
TIT_HID:
        LDA #10
        LDX #7
        JSR SET_VADDR
        LDA #0
        STA PPUDW
        STA PPUDW
        STA PPUDW
        STA PPUDW
        STA PPUDW
        STA PPUDW
        STA PPUDW
TIT_KEY:
        LDA STMR
        CMP #30
        BCC TIT_END
        LDA JOYV
        AND #$50
        BEQ TIT_END
        JSR START_GAME
TIT_END:
        JMP MAINLOOP

; ===========================================================================
; STATE 1 - PLAYING
; ===========================================================================
DO_PLAY:
        ; paddle: left / right at 3 px per frame
        LDA JOYV
        AND #1
        BEQ DPL_NL
        LDA PADX
        CMP #3
        BCC DPL_NL
        SEC
        SBC #3
        STA PADX
DPL_NL:
        LDA JOYV
        AND #2
        BEQ DPL_NR
        LDA PADX
        CMP #141
        BCS DPL_NR
        CLC
        ADC #3
        STA PADX
DPL_NR:
        JSR UPDATE_PADDLE_SPRITES
        LDA SERVE
        BEQ DPL_MOVE
        ; ball rides on the paddle until the serve timer runs out
        LDA PADX
        CLC
        ADC #4
        STA BX
        LDA #92
        STA BY
        LDA #1
        STA BVIS
        DEC SERT
        BNE DPL_AFTER
        LDA #0
        STA SERVE
        LDA #$FF
        STA VY
        LDA DIRX
        BEQ DPL_SVL
        LDA #1
        STA VX
        LDA #0
        STA DIRX
        JMP DPL_AFTER
DPL_SVL:
        LDA #$FF
        STA VX
        LDA #1
        STA DIRX
        JMP DPL_AFTER
DPL_MOVE:
        JSR BALL_MOVE
DPL_AFTER:
        JSR UPDATE_BALL_SPRITE
        LDA SCDL
        BEQ DPL_NS
        LDA #0
        STA SCDL
        JSR DRAW_HUD
DPL_NS:
        LDA BRKL
        BNE DPL_END
        ; level cleared
        LDA #3
        STA ST
        LDA #0
        STA STMR
        STA BVIS
        JSR UPDATE_BALL_SPRITE
        JSR SFX_CLEAR
DPL_END:
        JMP MAINLOOP

; ===========================================================================
; STATE 2 - GAME OVER
; ===========================================================================
DO_OVER:
        INC STMR
        LDA STMR
        CMP #60
        BCC DOV_END
        LDA JOYV
        AND #$50
        BEQ DOV_END
        JSR SHOW_TITLE
        LDA #0
        STA ST
        STA STMR
DOV_END:
        JMP MAINLOOP

; ===========================================================================
; STATE 3 - LEVEL CLEAR
; ===========================================================================
DO_CLEAR:
        INC STMR
        LDA STMR
        CMP #120
        BCC DCL_END
        INC LEVEL
        JSR SCORE100
        JSR BUILD_BRICKS
        LDA #1
        STA SCDL
        STA SERVE
        STA ST
        LDA #50
        STA SERT
        LDA #0
        STA STMR
DCL_END:
        JMP MAINLOOP

; ===========================================================================
; audio: music sequencer (CH1 lead, CH3 bass, CH4 drums) + SFX on CH2
; ===========================================================================
AUDIO_INIT:
        LDA #0
        STA M1CNT
        STA M1IDX
        STA M3CNT
        STA M3IDX
        STA M4CNT
        STA M4IDX
        STA SFXC
        STA SND1P
        STA SND2P
        STA SND2C
        STA SND3P
        STA SND3C
        STA SND4P
        STA SND4C
        LDA #$49
        STA SND1C
        LDA #10
        STA SND3C
        RTS

AUDIO_TICK:
        ; ---- CH1 lead
        LDA M1CNT
        BEQ M1_FETCH
        DEC M1CNT
        JMP M1_END
M1_FETCH:
        LDX M1IDX
        LDA LEAD_N,X
        CMP #$FF
        BNE M1_STORE
        LDX #0
        LDA LEAD_N,X
        STX M1IDX
M1_STORE:
        STA SND1P
        LDA LEAD_D,X
        STA M1CNT
        INX
        STX M1IDX
M1_END:
        ; ---- CH3 bass
        LDA M3CNT
        BEQ M3_FETCH
        DEC M3CNT
        JMP M3_END
M3_FETCH:
        LDX M3IDX
        LDA BASS_N,X
        CMP #$FF
        BNE M3_STORE
        LDX #0
        LDA BASS_N,X
        STX M3IDX
M3_STORE:
        STA SND3P
        BEQ M3_OFF
        LDA #10
        STA SND3C
        JMP M3_DUR
M3_OFF:
        LDA #0
        STA SND3C
M3_DUR:
        LDA BASS_D,X
        STA M3CNT
        INX
        STX M3IDX
M3_END:
        ; ---- CH4 noise drums
        LDA M4CNT
        BEQ M4_FETCH
        DEC M4CNT
        JMP M4_END
M4_FETCH:
        LDX M4IDX
        LDA DRUM_N,X
        CMP #$FF
        BNE M4_STORE
        LDX #0
        LDA DRUM_N,X
        STX M4IDX
M4_STORE:
        BEQ M4_OFF
        SEC
        SBC #1
        STA SND4P
        LDA #5
        STA SND4C
        JMP M4_DUR
M4_OFF:
        LDA #0
        STA SND4C
M4_DUR:
        LDA DRUM_D,X
        STA M4CNT
        INX
        STX M4IDX
M4_END:
        ; ---- SFX on CH2 (period sweep + linear volume decay)
        LDA SFXC
        BEQ AU_END
        DEC SFXC
        BEQ SX_OFF
        LDA SFXC
        CMP #16
        BCC SX_V
        LDA #15
SX_V:
        ORA #$80
        STA SND2C
        LDA SFXD
        BNE SX_DN
        DEC SND2P
        JMP AU_END
SX_DN:
        INC SND2P
        JMP AU_END
SX_OFF:
        LDA #0
        STA SND2C
        STA SND2P
AU_END:
        RTS

SFX_PLAY:
        STA SND2P
        STX SFXC
        LDA #$8F
        STA SND2C
        RTS
SFX_BRICK:
        LDA #0
        STA SFXD
        LDA #46
        LDX #10
        JMP SFX_PLAY
SFX_PADDLE:
        LDA #0
        STA SFXD
        LDA #150
        LDX #10
        JMP SFX_PLAY
SFX_LOSE:
        LDA #1
        STA SFXD
        LDA #24
        LDX #44
        JMP SFX_PLAY
SFX_CLEAR:
        LDA #0
        STA SFXD
        LDA #100
        LDX #66
        JMP SFX_PLAY

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        ; coral brick strip row 5, mint brick strip row 8
        LDA #5
        STA PBR
        LDA #2
        STA PBC
        LDA #8
        STA PBN
        LDA #T_BRKL
        STA PBL
        LDA #T_BRKR
        STA PBRT
        JSR PUT_BRICKS
        LDA #8
        STA PBR
        LDA #T_MBRKL
        STA PBL
        LDA #T_MBRKR
        STA PBRT
        JSR PUT_BRICKS
        ; "blood-8" row 1 col 6
        LDA #6
        STA TXTC
        LDA #1
        STA TXTR
        LDA #<S_BLOOD
        STA TXTPL
        LDA #>S_BLOOD
        STA TXTPH
        JSR DRAW_TEXT
        ; "BRICKFALL" row 3 col 5
        LDA #5
        STA TXTC
        LDA #3
        STA TXTR
        LDA #<S_BRICK
        STA TXTPL
        LDA #>S_BRICK
        STA TXTPH
        JSR DRAW_TEXT
        ; "4 kb ram" row 7 col 1
        LDA #1
        STA TXTC
        LDA #7
        STA TXTR
        LDA #<S_RAM
        STA TXTPL
        LDA #>S_RAM
        STA TXTPH
        JSR DRAW_TEXT
        ; "4 colours" row 7 col 11
        LDA #11
        STA TXTC
        LDA #<S_COL
        STA TXTPL
        LDA #>S_COL
        STA TXTPH
        JSR DRAW_TEXT
        ; "attract mode" row 12 col 4
        LDA #4
        STA TXTC
        LDA #12
        STA TXTR
        LDA #<S_ATTR
        STA TXTPL
        LDA #>S_ATTR
        STA TXTPH
        JSR DRAW_TEXT
        JSR HIDE3
        RTS

SHOW_GAMEOVER:
        JSR CLEAR_MAP
        JSR HIDE3
        ; "GAME OVER" row 5 col 5
        LDA #5
        STA TXTC
        LDA #5
        STA TXTR
        LDA #<S_OVER
        STA TXTPL
        LDA #>S_OVER
        STA TXTPH
        JSR DRAW_TEXT
        ; "score" row 7 col 6
        LDA #6
        STA TXTC
        LDA #7
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        ; score digits row 7 cols 12..15
        LDA #7
        LDX #12
        JSR SET_VADDR
        LDA SC3
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC2
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC1
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC0
        CLC
        ADC #T_DIG0
        STA PPUDW
        ; "press a" row 10 col 6
        LDA #6
        STA TXTC
        LDA #10
        STA TXTR
        LDA #<S_PRESSA
        STA TXTPL
        LDA #>S_PRESSA
        STA TXTPH
        JSR DRAW_TEXT
        RTS

START_GAME:
        LDA #0
        STA SC0
        STA SC1
        STA SC2
        STA SC3
        STA STMR
        STA BVIS
        STA VX
        STA VY
        LDA #3
        STA LIVES
        LDA #1
        STA LEVEL
        STA SCDL
        STA SERVE
        LDA #50
        STA SERT
        LDA #64
        STA PADX
        JSR CLEAR_MAP
        JSR BUILD_BRICKS
        JSR DRAW_HUD
        LDA #1
        STA ST
        RTS

; ===========================================================================
; playfield helpers
; ===========================================================================
; A = row (0..14), X = col (0..19) -> VRAM pointer = $1000 + row*20 + col
SET_VADDR:
        STA T0
        STX T1
        ASL A
        ASL A
        ASL A
        ASL A
        STA T2
        LDA T0
        ASL A
        ASL A
        CLC
        ADC T2
        STA T2
        LDA #$10
        ADC #$00
        STA T3
        LDA T2
        CLC
        ADC T1
        STA PPUAL
        LDA T3
        ADC #$00
        STA PPUAH
        RTS

; A = row, X = col -> A = tile at that map cell
GET_TILE:
        JSR SET_VADDR
        LDA PPUDR
        RTS

; A = row, X = col, TVAL = tile -> writes the cell
PUT_TILE:
        JSR SET_VADDR
        LDA TVAL
        STA PPUDW
        RTS

; A = pixel y, X = pixel x -> A = tile there
TILE_AT_PX:
        LSR A
        LSR A
        LSR A
        STA T0
        TXA
        LSR A
        LSR A
        LSR A
        TAX
        LDA T0
        JSR GET_TILE
        RTS

; draws TXTPL/TXTPH (zero-terminated ASCII, stored as tile indices) at TXTC/TXTR
DRAW_TEXT:
        LDA TXTR
        LDX TXTC
        JSR SET_VADDR
        LDY #0
DT_LP:
        LDA (TXTPL),Y
        BEQ DT_END
        CMP #32
        BNE DT_A
        LDA #0
        JMP DT_PUT
DT_A:
        CMP #48
        BCC DT_UP
        CMP #58
        BCS DT_UP
        SEC
        SBC #48
        CLC
        ADC #T_DIG0
        JMP DT_PUT
DT_UP:
        CMP #65
        BCC DT_LOW
        CMP #91
        BCS DT_LOW
        SEC
        SBC #65
        CLC
        ADC #T_LET0
        JMP DT_PUT
DT_LOW:
        CMP #97
        BCC DT_SYM
        CMP #123
        BCS DT_SYM
        SEC
        SBC #97
        CLC
        ADC #T_MLET0
        JMP DT_PUT
DT_SYM:
        CMP #45
        BNE DT_SYM2
        LDA #T_DASH
        JMP DT_PUT
DT_SYM2:
        CMP #33
        BNE DT_BLANK
        LDA #T_EXCL
        JMP DT_PUT
DT_BLANK:
        LDA #0
DT_PUT:
        STA PPUDW
        INY
        JMP DT_LP
DT_END:
        RTS

CLEAR_MAP:
        LDA #0
        STA PPUAL
        LDA #$10
        STA PPUAH
        LDY #0
        LDA #0
CM_1:
        STA PPUDW
        INY
        BNE CM_1
        LDY #44
CM_2:
        STA PPUDW
        DEY
        BNE CM_2
        RTS

; PBR = row, PBC = col, PBN = brick pairs, PBL / PBRT = left / right tiles
PUT_BRICKS:
        LDA PBR
        LDX PBC
        JSR SET_VADDR
        LDY PBN
PB_LP:
        LDA PBL
        STA PPUDW
        LDA PBRT
        STA PPUDW
        DEY
        BNE PB_LP
        RTS

BUILD_BRICKS:
        LDA #40
        STA BRKL
        LDA #2
        LDX #2
        JSR SET_VADDR
        LDA LEVEL
        AND #1
        STA T3
        LDX #0
BB_ROW:
        LDA T3
        BEQ BB_L2
        LDA BRK_L1,X
        STA T0
        LDA BRK_R1,X
        STA T1
        JMP BB_GO
BB_L2:
        LDA BRK_L2,X
        STA T0
        LDA BRK_R2,X
        STA T1
BB_GO:
        LDY #8
BB_LP:
        LDA T0
        STA PPUDW
        LDA T1
        STA PPUDW
        DEY
        BNE BB_LP
        LDA #0
        STA PPUDW
        STA PPUDW
        STA PPUDW
        STA PPUDW
        INX
        CPX #5
        BNE BB_ROW
        RTS

; score row 0 cols 1..4, lives icons row 0 cols 15..17
DRAW_HUD:
        LDA #0
        LDX #1
        JSR SET_VADDR
        LDA SC3
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC2
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC1
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA SC0
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA #0
        LDX #15
        JSR SET_VADDR
        LDX #0
HUD_LP:
        TXA
        CMP LIVES
        BCC HUD_ON
        LDA #0
        JMP HUD_PUT
HUD_ON:
        LDA #T_LIFE
HUD_PUT:
        STA PPUDW
        INX
        TXA
        CMP #3
        BNE HUD_LP
        RTS

SCORE10:
        INC SC1
        LDA SC1
        CMP #10
        BNE SC_DONE
        LDA #0
        STA SC1
        INC SC2
        LDA SC2
        CMP #10
        BNE SC_DONE
        LDA #0
        STA SC2
        INC SC3
        LDA SC3
        CMP #10
        BNE SC_DONE
        LDA #9
        STA SC3
        STA SC2
        STA SC1
SC_DONE:
        LDA #1
        STA SCDL
        RTS

SCORE100:
        INC SC2
        LDA SC2
        CMP #10
        BNE S1_DONE
        LDA #0
        STA SC2
        INC SC3
        LDA SC3
        CMP #10
        BNE S1_DONE
        LDA #9
        STA SC3
S1_DONE:
        LDA #1
        STA SCDL
        RTS

; ===========================================================================
; sprites
; ===========================================================================
HIDE3:
        LDA #0
        STA OAMIX
        LDX #3
H3_LP:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        DEX
        BNE H3_LP
        RTS

UPDATE_PADDLE_SPRITES:
        LDA #0
        STA OAMIX
        LDA PADX
        STA OAMDT
        LDA #100
        STA OAMDT
        LDA #T_PADL
        STA OAMDT
        LDA #0
        STA OAMDT
        LDA PADX
        CLC
        ADC #8
        STA OAMDT
        LDA #100
        STA OAMDT
        LDA #T_PADR
        STA OAMDT
        LDA #0
        STA OAMDT
        RTS

UPDATE_BALL_SPRITE:
        LDA #8
        STA OAMIX
        LDA BVIS
        BEQ UB_HIDE
        LDA BX
        STA OAMDT
        LDA BY
        STA OAMDT
        LDA #T_BALL
        STA OAMDT
        LDA #0
        STA OAMDT
        RTS
UB_HIDE:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        RTS

; ===========================================================================
; ball physics
; ===========================================================================
FLIP_VX:
        LDA #0
        SEC
        SBC VX
        STA VX
        RTS

FLIP_VY:
        LDA #0
        SEC
        SBC VY
        STA VY
        RTS

ERASE_BRICK:
        LDA BCOL
        AND #$FE
        STA BCOL
        LDA BROW
        LDX BCOL
        JSR SET_VADDR
        LDA #0
        STA PPUDW
        STA PPUDW
        DEC BRKL
        JSR SCORE10
        RTS

; A = rel (ball centre offset 0..16 from paddle left)
; left edge sends the ball left at speed 2, right edge sends it right at
; speed 2, and the flat middle slows the horizontal speed to 1 (same
; direction). Switching between speed 1 and 2 changes the ball's diagonal
; lattice, so it can never settle into a closed 45-degree orbit.
PADDLE_BOUNCE:
        CMP #6
        BCC PB_LEFT
        CMP #11
        BCS PB_RIGHT
        LDA VX
        BMI PB_MID_NEG
        LDA #1
        STA VX
        JMP PB_SET
PB_MID_NEG:
        LDA #$FF
        STA VX
        JMP PB_SET
PB_LEFT:
        LDA #$FE
        STA VX
        JMP PB_SET
PB_RIGHT:
        LDA #2
        STA VX
PB_SET:
        LDA #$FE
        STA VY
        LDA #95
        STA BY
        JSR SFX_PADDLE
        RTS

LOSE_LIFE:
        DEC LIVES
        LDA #1
        STA SCDL
        LDA #0
        STA BVIS
        JSR SFX_LOSE
        LDA LIVES
        BNE LL_SERVE
        LDA #2
        STA ST
        LDA #0
        STA STMR
        JSR SHOW_GAMEOVER
        LDA #0
        STA SCDL
        RTS
LL_SERVE:
        LDA #1
        STA SERVE
        LDA #60
        STA SERT
        RTS

BALL_MOVE:
        ; ---------- X axis ----------
        LDA BX
        CLC
        ADC VX
        STA CBX
        CMP #2
        BCS BM_XR
        LDA #2
        STA CBX
        JSR FLIP_VX
        JMP BM_XT
BM_XR:
        LDA CBX
        CMP #145
        BCC BM_XT
        LDA #144
        STA CBX
        JSR FLIP_VX
BM_XT:
        LDA CBX
        CLC
        ADC #4
        TAX
        LDA BY
        CLC
        ADC #4
        JSR TILE_AT_PX
        BEQ BM_XOK
        CMP #5
        BCS BM_XOK
        LDA CBX
        CLC
        ADC #4
        LSR A
        LSR A
        LSR A
        STA BCOL
        LDA BY
        CLC
        ADC #4
        LSR A
        LSR A
        LSR A
        STA BROW
        JSR ERASE_BRICK
        JSR FLIP_VX
        JSR SFX_BRICK
        JMP BM_XEND
BM_XOK:
        LDA CBX
        STA BX
BM_XEND:
        ; ---------- Y axis ----------
        LDA BY
        CLC
        ADC VY
        STA CBY
        CMP #2
        BCS BM_YT
        LDA #2
        STA CBY
        JSR FLIP_VY
BM_YT:
        LDA BX
        CLC
        ADC #4
        TAX
        LDA CBY
        CLC
        ADC #4
        JSR TILE_AT_PX
        BEQ BM_YOK
        CMP #5
        BCS BM_YOK
        LDA BX
        CLC
        ADC #4
        LSR A
        LSR A
        LSR A
        STA BCOL
        LDA CBY
        CLC
        ADC #4
        LSR A
        LSR A
        LSR A
        STA BROW
        JSR ERASE_BRICK
        JSR FLIP_VY
        JSR SFX_BRICK
        JMP BM_YEND
BM_YOK:
        LDA VY
        BMI BM_YOK2
        LDA CBY
        CLC
        ADC #4
        CMP #101
        BCC BM_YOK2
        CMP #112
        BCS BM_YOK2
        LDA BX
        CLC
        ADC #4
        CMP PADX
        BCC BM_YOK2
        SEC
        SBC PADX
        CMP #17
        BCS BM_YOK2
        JSR PADDLE_BOUNCE
        JMP BM_YEND
BM_YOK2:
        LDA CBY
        STA BY
BM_YEND:
        LDA BY
        CMP #116
        BCC BM_DONE
        JSR LOSE_LIFE
BM_DONE:
        RTS

; ===========================================================================
; DATA
; ===========================================================================
        .org $5000
TILES:
;@@TILES@@

        .org $5600
S_BLOOD:
        .asciiz 'blood-8'
S_BRICK:
        .asciiz 'BRICKFALL'
S_RAM:
        .asciiz '4 kb ram'
S_COL:
        .asciiz '4 colours'
S_ATTR:
        .asciiz 'attract mode'
S_PRESS:
        .asciiz 'PRESS A'
S_OVER:
        .asciiz 'GAME OVER'
S_SCORE:
        .asciiz 'score'
S_PRESSA:
        .asciiz 'press a'

BRK_L1:
        .byte T_BRKL, T_MBRKL, T_BRKL, T_MBRKL, T_BRKL
BRK_R1:
        .byte T_BRKR, T_MBRKR, T_BRKR, T_MBRKR, T_BRKR
BRK_L2:
        .byte T_MBRKL, T_BRKL, T_MBRKL, T_BRKL, T_MBRKL
BRK_R2:
        .byte T_MBRKR, T_BRKR, T_MBRKR, T_BRKR, T_MBRKR

        .org $5700
; lead melody - period bytes (0 = rest), 150 BPM sixteenths = 6 frames each
LEAD_N:
        .byte 36, 0, 27, 0, 30, 36, 0, 40, 36, 0, 45, 54, 0
        .byte 36, 0, 27, 0, 24, 27, 30, 36, 0, 40, 45, 0, 54, 0
        .byte 45, 0, 34, 0, 27, 30, 34, 45, 0, 54, 45, 0, 69, 0
        .byte 48, 0, 40, 0, 30, 34, 36, 40, 0, 48, 40, 0, 61, 0
        .byte 27, 0, 22, 0, 24, 27, 30, 36, 0, 40, 36, 0, 54, 0
        .byte 45, 0, 34, 0, 27, 30, 34, 45, 0, 54, 45, 0, 69, 0
        .byte 36, 0, 30, 0, 22, 24, 30, 36, 0, 45, 36, 0, 61, 0
        .byte 40, 0, 30, 0, 24, 27, 30, 40, 0, 48, 40, 0, 61, 0
        .byte $FF
LEAD_D:
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 12, 12, 12
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6
        .byte 6, 6, 6, 6, 6, 6, 12, 6, 6, 6, 6, 6, 12, 6

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 145, 145, 97, 145, 72, 145, 97, 145
        .byte 145, 145, 97, 145, 72, 145, 97, 145
        .byte 183, 183, 122, 183, 91, 122, 183, 122
        .byte 163, 163, 109, 163, 81, 109, 163, 109
        .byte 145, 145, 97, 145, 72, 145, 97, 145
        .byte 183, 183, 122, 183, 91, 122, 183, 122
        .byte 122, 122, 81, 122, 61, 81, 122, 81
        .byte 163, 163, 109, 163, 81, 109, 163, 109
        .byte $FF
BASS_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; drums - noise period + 1 (7 = hat, 41 = snare), 0 = rest, 4-bar loop
DRUM_N:
        .byte 7, 0, 7, 0, 41, 0, 7, 0, 7, 0, 7, 0, 41, 0, 7, 7
        .byte 7, 0, 7, 7, 41, 0, 7, 0, 7, 0, 7, 7, 41, 0, 7, 0
        .byte 7, 0, 7, 0, 41, 0, 7, 0, 7, 0, 7, 0, 41, 0, 7, 7
        .byte 7, 0, 7, 7, 41, 0, 7, 0, 7, 0, 7, 0, 41, 7, 7, 41
        .byte $FF
DRUM_D:
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
