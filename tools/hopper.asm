; ===========================================================================
; HOPPER - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; Frogger on a striped 20 x 15 screen: the runner (sprite 0) hops 8 px at a
; time (bit0 left, bit1 right, bit2 up, bit3 down) from the grass start row
; across five road lanes to the gold home band on row 2. Ten cars (sprites
; 1..10, two per lane) sweep left and right and wrap around the screen; every
; lane has its own direction and speed and every goal raises the level, which
; speeds each lane up (2/1/2/1/2 -> capped at 4 px a frame). A goal scores
; +100. Cars that touch the runner cost a life (3 lives); game over shows the
; score. Title, game-over screens, 3-channel music loop and CH2 sound effects.
;
; rows: 0 HUD, 2 home, 4/6/8/10/12 road lanes (lanes 4..0 top to bottom),
;       odd rows 3..13 grass strips, 14 grass.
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
PX    = $00
PY    = $01
HDX   = $02
HDY   = $03
HOPT  = $04
ST    = $05
STMR  = $06
SCDL  = $07
JOYV  = $08
LIVES = $09
LEVEL = $0A
PAUSE = $0B
T0    = $0C
T1    = $0D
T2    = $0E
T3    = $0F
TXTC  = $10
TXTR  = $11
TXTPL = $12
TXTPH = $13
TVAL  = $14
PTRL  = $15
PTRH  = $16
M1IDX = $17
M1CNT = $18
M3IDX = $19
M3CNT = $1A
M4IDX = $1B
M4CNT = $1C
SFXC  = $1D
SFXD  = $1E
WA    = $1F
WB    = $20
WC    = $21
WD    = $22
WE    = $23
WF    = $24
ROWC  = $25
SC0   = $26
SC1   = $27
SC2   = $28
SC3   = $29

; ---- RAM ------------------------------------------------------------------
CARX  = $0300            ; 10 car x positions
META  = $0310            ; 5 lanes: bit7 dir (1 = right), bits 0..2 speed

; ---- tile indices ---------------------------------------------------------
T_ROAD   = 1
T_GRASS  = 2
T_HOME   = 3
T_CAR1   = 4
T_CAR2   = 5
T_RUNNER = 6
T_DIG0   = 7
T_LET0   = 17
T_MLET0  = 43
T_DASH   = 69
T_EXCL   = 70

START_X  = 76
START_Y  = 104
MIN_X    = 12
MAX_X    = 148
HOME_Y   = 16

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        JSR HIDE_ACT
        ; upload 71 tiles (1136 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #71
RS_TLP:
        LDY #0
RS_TB:
        LDA (PTRL),Y
        STA PPUDW
        INY
        CPY #16
        BNE RS_TB
        LDA PTRL
        CLC
        ADC #16
        STA PTRL
        BCC RS_TNC
        INC PTRH
RS_TNC:
        DEX
        BNE RS_TLP

        JSR AUDIO_INIT
        JSR SHOW_TITLE
        LDA #0
        STA ST
        STA STMR
        STA SCDL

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
        JMP DO_OVER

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
        LDA #11
        STA TXTR
        LDA #<S_PRESS
        STA TXTPL
        LDA #>S_PRESS
        STA TXTPH
        JSR DRAW_TEXT
        JMP TIT_KEY
TIT_HID:
        LDA #11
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
; STATE 1 - PLAY
; ===========================================================================
DO_PLAY:
        LDA PAUSE
        BEQ PL_ACT
        DEC PAUSE
        JMP PL_END
PL_ACT:
        LDA HOPT
        BEQ PL_INPUT
        ; ---- hop in progress
        JSR MOVE_PLAYER
        JSR CHECK_HIT
        LDA PAUSE
        BEQ HP_NOP
        JMP PL_END
HP_NOP:
        LDA HOPT
        BEQ HP_LAND
        JMP PL_CARS
HP_LAND:
        LDA PY
        CMP #HOME_Y
        BEQ HP_GOAL
        JMP PL_CARS
HP_GOAL:
        JSR DO_GOAL
        JMP PL_END
PL_INPUT:
        LDA JOYV
        AND #$01
        BEQ PL_IR
        LDA PX
        CMP #20
        BCC PL_IR
        LDA #$FE
        STA HDX
        LDA #0
        STA HDY
        JMP PL_GO
PL_IR:
        LDA JOYV
        AND #$02
        BEQ PL_IU
        LDA PX
        CMP #141
        BCS PL_IU
        LDA #2
        STA HDX
        LDA #0
        STA HDY
        JMP PL_GO
PL_IU:
        LDA JOYV
        AND #$04
        BEQ PL_ID
        LDA PY
        CMP #17
        BCC PL_ID
        LDA #0
        STA HDX
        LDA #$FE
        STA HDY
        JMP PL_GO
PL_ID:
        LDA JOYV
        AND #$08
        BEQ PL_CARS
        LDA PY
        CMP #104
        BCS PL_CARS
        LDA #0
        STA HDX
        LDA #2
        STA HDY
PL_GO:
        LDA #4
        STA HOPT
        JMP PL_CARS
PL_CARS:
        JSR MOVE_CARS
        JSR CHECK_HIT
PL_END:
        JSR UPDATE_SPRITES
        LDA SCDL
        BEQ PL_DONE
        LDA #0
        STA SCDL
        JSR DRAW_HUD
PL_DONE:
        JMP MAINLOOP

MOVE_PLAYER:
        LDA PX
        CLC
        ADC HDX
        STA PX
        LDA PY
        CLC
        ADC HDY
        STA PY
        DEC HOPT
        RTS

RESET_PLAYER:
        LDA #0
        STA HOPT
        STA HDX
        STA HDY
        LDA #START_X
        STA PX
        LDA #START_Y
        STA PY
        RTS

; ---------------------------------------------------------------------------
; cars: ten sprites, two per lane, wrapping at x = 160
; ---------------------------------------------------------------------------
MOVE_CARS:
        LDA #0
        STA ROWC                ; lane 0..4
MC_L:
        LDX ROWC
        LDA META,X
        STA WB
        AND #7
        STA WC                  ; lane speed
        LDA ROWC
        ASL A
        TAX                     ; X = first car of the lane
        LDA WB
        BMI MC_RIGHT
        ; ---- moving left (two cars)
        LDA CARX,X
        SEC
        SBC WC
        BCS MC_L1
        CLC
        ADC #160
MC_L1:
        STA CARX,X
        INX
        LDA CARX,X
        SEC
        SBC WC
        BCS MC_L2
        CLC
        ADC #160
MC_L2:
        STA CARX,X
        JMP MC_NEXT
MC_RIGHT:
        LDA CARX,X
        CLC
        ADC WC
        CMP #160
        BCC MC_R1
        SEC
        SBC #160
MC_R1:
        STA CARX,X
        INX
        LDA CARX,X
        CLC
        ADC WC
        CMP #160
        BCC MC_R2
        SEC
        SBC #160
MC_R2:
        STA CARX,X
MC_NEXT:
        INC ROWC
        LDA ROWC
        CMP #5
        BNE MC_L
        RTS

; ---------------------------------------------------------------------------
; collision: any car within 8 px in x and 8 px in y of the runner
; ---------------------------------------------------------------------------
CHECK_HIT:
        LDA PAUSE
        BNE CH_OUT
        LDX #0
CH_L:
        LDA #96
        STA WA
        TXA
        LSR A
        BEQ CH_Y
        ASL A
        ASL A
        ASL A
        ASL A
        STA WC
        LDA WA
        SEC
        SBC WC
        STA WA
CH_Y:
        LDA PY
        SEC
        SBC WA
        BPL CH_DY
        EOR #$FF
        CLC
        ADC #1
CH_DY:
        CMP #8
        BCS CH_N
        LDA CARX,X
        STA WD
        LDA PX
        SEC
        SBC WD
        BPL CH_DX
        EOR #$FF
        CLC
        ADC #1
CH_DX:
        CMP #8
        BCS CH_N
        JMP CRASH
CH_N:
        INX
        CPX #10
        BNE CH_L
CH_OUT:
        RTS

CRASH:
        LDA #0
        STA HOPT
        STA HDX
        STA HDY
        STA PAUSE
        DEC LIVES
        LDA #1
        STA SCDL
        JSR SFX_CRASH
        LDA LIVES
        BEQ CR_OVER
        JSR RESET_PLAYER
        LDA #60
        STA PAUSE
        RTS
CR_OVER:
        JMP GAME_OVER

GAME_OVER:
        LDA #0
        STA STMR
        STA PAUSE
        JSR HIDE_ACT
        JSR SFX_OVER
        JSR SHOW_OVER
        LDA #2
        STA ST
        JMP MAINLOOP

DO_GOAL:
        ; score += 100, level up (max 9), short freeze, back to the start row
        INC SC2
        LDA SC2
        CMP #10
        BNE DG_S
        LDA #0
        STA SC2
        INC SC3
        LDA SC3
        CMP #10
        BNE DG_S
        LDA #9
        STA SC3
        STA SC2
DG_S:
        LDA #1
        STA SCDL
        LDA LEVEL
        CMP #9
        BCS DG_P
        INC LEVEL
        JSR SET_SPEEDS
DG_P:
        JSR RESET_PLAYER
        LDA #30
        STA PAUSE
        JSR SFX_GOAL
        RTS

; lane speed = base + level - 1, capped at 4
SET_SPEEDS:
        LDX #0
SS_L:
        LDA BASESPD,X
        CLC
        ADC LEVEL
        SEC
        SBC #1
        CMP #5
        BCC SS_OK
        LDA #4
SS_OK:
        STA WA
        LDA META,X
        AND #$80
        CLC
        ADC WA
        STA META,X
        INX
        CPX #5
        BNE SS_L
        RTS

INIT_CARS:
        LDX #0
IC_X:
        LDA CARX0,X
        STA CARX,X
        INX
        CPX #10
        BNE IC_X
        LDX #0
IC_M:
        LDA DIRS,X
        STA WA
        LDA BASESPD,X
        CLC
        ADC WA
        STA META,X
        INX
        CPX #5
        BNE IC_M
        RTS

; ===========================================================================
; sprites
; ===========================================================================
PUT_SPR:
        LDA WA
        STA OAMDT
        LDA WB
        STA OAMDT
        LDA WC
        STA OAMDT
        LDA #0
        STA OAMDT
        RTS

HIDE_ACT:
        LDA #0
        STA OAMIX
        LDX #11
        JMP HIDE_N
HIDE_ALL:
        LDA #0
        STA OAMIX
        LDX #32
HIDE_N:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        DEX
        BNE HIDE_N
        RTS

UPDATE_SPRITES:
        LDA #0
        STA OAMIX
        ; sprite 0: runner (hidden while paused)
        LDA PX
        STA WA
        LDA PY
        STA WB
        LDA #0
        STA WC
        LDA PAUSE
        BNE US_P
        LDA #T_RUNNER
        STA WC
US_P:
        JSR PUT_SPR
        ; sprites 1..10: cars
        LDX #0
US_CL:
        LDA CARX,X
        STA WA
        ; lane = i >> 1, y = 96 - 16 * lane, tile alternates by lane
        TXA
        LSR A
        STA WD
        ASL A
        ASL A
        ASL A
        ASL A
        STA WC
        LDA #96
        SEC
        SBC WC
        STA WB
        LDA WD
        AND #1
        BEQ US_C1
        LDA #T_CAR2
        JMP US_C2
US_C1:
        LDA #T_CAR1
US_C2:
        STA WC
        JSR PUT_SPR
        INX
        CPX #10
        BNE US_CL
        RTS

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        JSR HIDE_ACT
        ; mini diorama: grass row 8, road row 9, grass row 10
        LDA #T_GRASS
        STA WA
        LDA #8
        JSR DRAW_TROW
        LDA #T_ROAD
        STA WA
        LDA #9
        JSR DRAW_TROW
        LDA #T_GRASS
        STA WA
        LDA #10
        JSR DRAW_TROW
        ; "blood-8" row 2 col 6
        LDA #6
        STA TXTC
        LDA #2
        STA TXTR
        LDA #<S_BLOOD
        STA TXTPL
        LDA #>S_BLOOD
        STA TXTPH
        JSR DRAW_TEXT
        ; "HOPPER" row 4 col 7
        LDA #7
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_HOPPER
        STA TXTPL
        LDA #>S_HOPPER
        STA TXTPH
        JSR DRAW_TEXT
        ; "PRESS A" row 11 col 7
        LDA #7
        STA TXTC
        LDA #11
        STA TXTR
        LDA #<S_PRESS
        STA TXTPL
        LDA #>S_PRESS
        STA TXTPH
        JSR DRAW_TEXT
        ; "attract mode" row 13 col 4
        LDA #4
        STA TXTC
        LDA #13
        STA TXTR
        LDA #<S_ATTR
        STA TXTPL
        LDA #>S_ATTR
        STA TXTPH
        JSR DRAW_TEXT
        RTS

SHOW_OVER:
        JSR CLEAR_MAP
        JSR HIDE_ACT
        LDA #T_HOME
        STA WA
        LDA #2
        JSR DRAW_TROW
        LDA #T_GRASS
        STA WA
        LDA #14
        JSR DRAW_TROW
        ; "game over" row 4 col 5
        LDA #5
        STA TXTC
        LDA #4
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
        ; digits row 7 cols 12..15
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
        STA PAUSE
        LDA #3
        STA LIVES
        LDA #1
        STA LEVEL
        JSR CLEAR_MAP
        JSR DRAW_FIELD
        ; "score" row 0 col 1 and "lives" row 0 col 12
        LDA #1
        STA TXTC
        LDA #0
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        LDA #12
        STA TXTC
        LDA #0
        STA TXTR
        LDA #<S_LIVES
        STA TXTPL
        LDA #>S_LIVES
        STA TXTPH
        JSR DRAW_TEXT
        JSR INIT_CARS
        JSR RESET_PLAYER
        JSR DRAW_HUD
        JSR UPDATE_SPRITES
        LDA #1
        STA ST
        RTS

; home band on row 2, grass on odd rows 3..14, road on even rows 4..12
DRAW_FIELD:
        LDA #T_HOME
        STA WA
        LDA #2
        JSR DRAW_TROW
        LDA #3
        STA ROWC
DF_R:
        LDA ROWC
        AND #1
        BEQ DF_ROAD
        LDA #T_GRASS
        JMP DF_PUT
DF_ROAD:
        LDA #T_ROAD
DF_PUT:
        STA WA
        LDA ROWC
        JSR DRAW_TROW
        INC ROWC
        LDA ROWC
        CMP #15
        BNE DF_R
        RTS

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

; A = start period, X = duration, SFXD preset by the caller
SFX_PLAY:
        STA SND2P
        STX SFXC
        LDA #$8F
        STA SND2C
        RTS
SFX_GOAL:
        LDA #0
        STA SFXD
        LDA #120
        LDX #30
        JMP SFX_PLAY
SFX_CRASH:
        LDA #1
        STA SFXD
        LDA #25
        LDX #40
        JMP SFX_PLAY
SFX_OVER:
        LDA #1
        STA SFXD
        LDA #60
        LDX #90
        JMP SFX_PLAY

; ===========================================================================
; tilemap helpers
; ===========================================================================
; A = row (0..14), X = col (0..19) -> sets the VRAM address register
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

; fills one whole row with tile WA; A = row
DRAW_TROW:
        STA WC
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA WA
TR_L:
        STA PPUDW
        DEX
        BNE TR_L
        RTS

; score digits row 0 cols 7..10, lives digit row 0 col 18
DRAW_HUD:
        LDA #0
        LDX #7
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
        LDX #18
        JSR SET_VADDR
        LDA LIVES
        CLC
        ADC #T_DIG0
        STA PPUDW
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
S_HOPPER:
        .asciiz 'HOPPER'
S_PRESS:
        .asciiz 'PRESS A'
S_ATTR:
        .asciiz 'attract mode'
S_OVER:
        .asciiz 'game over'
S_SCORE:
        .asciiz 'score'
S_LIVES:
        .asciiz 'lives'
S_PRESSA:
        .asciiz 'press a'

; lane geometry: lane l sits at y = 96 - 16 * l (96, 80, 64, 48, 32)
; lane direction: bit7 set = cars move right
DIRS:
        .byte 128, 0, 128, 0, 128
BASESPD:
        .byte 2, 1, 2, 1, 2
; starting x of the ten cars: two per lane, 80 px apart
CARX0:
        .byte 24, 104
        .byte 56, 136
        .byte 8, 88
        .byte 40, 120
        .byte 24, 104

        .org $5700
; lead - pulse periods (24000 / (p + 1)), eighth notes = 12 frames
LEAD_N:
        .byte 45, 35, 30, 35, 45, 35, 30, 35
        .byte 54, 45, 35, 45, 54, 45, 35, 0
        .byte 68, 54, 45, 54, 68, 54, 45, 0
        .byte 60, 48, 40, 48, 60, 0, 40, 0
        .byte $FF
LEAD_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 121, 121, 60, 121, 121, 121, 60, 121
        .byte 144, 144, 72, 144, 144, 144, 72, 144
        .byte 182, 182, 91, 182, 182, 182, 91, 182
        .byte 162, 162, 81, 162, 162, 162, 81, 162
        .byte $FF
BASS_D:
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
