; ===========================================================================
; GALAX - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; Space-invaders style shooter. A 4 x 8 formation of 32 aliens lives on the
; tilemap (tiles 1/2 are two animated frames), marches left and right one
; column per step, drops a row at the edges and speeds up every wave. The
; player ship is two sprites (0/1), fires one bullet at a time (sprite 4,
; bit4 A) and dodges bombs (sprites 5..7) that the formation drops from the
; lowest alien in a pseudo-random column. 3 lives, score per hit by row
; (30 / 20 / 10 / 10), clear all 32 to advance a wave. Title, wave banner and
; game-over screens, 3-channel music loop and CH2 sound effects.
;
; sprites: 0/1 ship halves (x = SX / SX+8, y = 104), 4 bullet, 5..7 bombs.
; joypad: bit0 left, bit1 right, bit4 A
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
SX    = $00
BX    = $01
BLY   = $02
FR    = $03
FC    = $04
ALIVE = $05
MDIR  = $06
MRCH  = $07
MCNT  = $08
ANIM  = $09
ST    = $0A
STMR  = $0B
SCDL  = $0C
JOYV  = $0D
LFSR  = $0E
WAVE  = $0F
LIVES = $10
BACT  = $11
BCOOL = $12
FT    = $13
FIREV = $14
BSPD  = $15
HITMR = $16
T0    = $17
T1    = $18
T2    = $19
T3    = $1A
TXTC  = $1B
TXTR  = $1C
TXTPL = $1D
TXTPH = $1E
TVAL  = $1F
PTRL  = $20
PTRH  = $21
M1IDX = $22
M1CNT = $23
M3IDX = $24
M3CNT = $25
M4IDX = $26
M4CNT = $27
SFXC  = $28
SFXD  = $29
WA    = $2A
WB    = $2B
WC    = $2C
WD    = $2D
WE    = $2E
WF    = $2F
ROWC  = $30
SC0   = $31
SC1   = $32
SC2   = $33
SC3   = $34
SWP   = $35

; ---- RAM ------------------------------------------------------------------
MASK  = $0300            ; 32 bytes: 1 = alien alive, 0 = dead
BOMX  = $0350            ; 3 bomb x
BOMY  = $0360            ; 3 bomb y ($FF = slot free)

; ---- tile indices ---------------------------------------------------------
T_ALIEN1 = 1
T_ALIEN2 = 2
T_SHIPL  = 3
T_SHIPR  = 4
T_BULLET = 5
T_BOMB   = 6
T_STAR   = 7
T_BASE   = 8
T_DIG0   = 9
T_LET0   = 19
T_MLET0  = 45
T_DASH   = 71
T_EXCL   = 72

PLAYER_Y = 104

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        JSR HIDE_ALL
        ; upload 73 tiles (1168 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #73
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
        LDA #$A5
        STA LFSR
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
        JSR LFSR_STEP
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
        JMP DO_BANNER

LFSR_STEP:
        LDA LFSR
        LSR A
        BCC LS_ST
        EOR #$B4
LS_ST:
        STA LFSR
        RTS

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
; STATE 3 - WAVE BANNER (100 frames, then the wave starts)
; ===========================================================================
DO_BANNER:
        INC STMR
        LDA STMR
        CMP #100
        BCC DOB_END
        JSR START_WAVE
DOB_END:
        JMP MAINLOOP

; ===========================================================================
; STATE 1 - PLAY
; ===========================================================================
DO_PLAY:
        LDA HITMR
        BEQ PL_INPUT
        DEC HITMR
        JMP PL_MARCH
PL_INPUT:
        ; ---- left / right (2 px a frame, clamp 4 .. 144)
        LDA JOYV
        AND #$01
        BEQ PL_NL
        LDA SX
        CMP #6
        BCC PL_NL
        SEC
        SBC #2
        STA SX
PL_NL:
        LDA JOYV
        AND #$02
        BEQ PL_NR
        LDA SX
        CMP #143
        BCS PL_NR
        CLC
        ADC #2
        STA SX
PL_NR:
        LDA BCOOL
        BEQ PL_CF
        DEC BCOOL
PL_CF:
        LDA JOYV
        AND #$10
        BEQ PL_MARCH
        LDA BACT
        BNE PL_MARCH
        LDA BCOOL
        BNE PL_MARCH
        ; ---- fire
        LDA #1
        STA BACT
        LDA SX
        CLC
        ADC #4
        STA BX
        LDA #96
        STA BLY
        LDA #14
        STA BCOOL
        JSR SFX_SHOOT
PL_MARCH:
        DEC MCNT
        BNE PL_AFTERM
        LDA MRCH
        STA MCNT
        JSR MARCH
PL_AFTERM:
        ; ---- enemy fire (not while the ship is recovering)
        LDA HITMR
        BNE PL_AFTERF
        DEC FT
        BNE PL_AFTERF
        LDA FIREV
        STA FT
        JSR ENEMY_FIRE
PL_AFTERF:
        ; ---- bullet
        LDA BACT
        BEQ PL_BOMBS
        JSR BULLET_STEP
PL_BOMBS:
        JSR BOMBS_STEP
        ; ---- wave cleared?
        LDA ALIVE
        BNE PL_SPR
        INC WAVE
        JSR SFX_WAVE
        JSR SHOW_BANNER_STATE
        JMP MAINLOOP
PL_SPR:
        JSR UPDATE_SPRITES
        LDA SCDL
        BEQ PL_DONE
        LDA #0
        STA SCDL
        JSR DRAW_HUD
PL_DONE:
        JMP MAINLOOP

; ===========================================================================
; formation: erase old span, step FC/FR/MDIR, draw the new span
; ===========================================================================
MARCH:
        JSR ERASE_FM
        LDA MDIR
        BMI MA_L
        LDA FC
        CMP #4
        BCC MA_R
        JMP MA_EDGE
MA_R:
        INC FC
        JMP MA_CHK
MA_L:
        LDA FC
        CMP #1
        BEQ MA_EDGE
        DEC FC
        JMP MA_CHK
; edge reached: bounce, and drop one row on every second bounce
MA_EDGE:
        LDA MDIR
        EOR #$FF
        CLC
        ADC #1
        STA MDIR
        LDA SWP
        EOR #1
        STA SWP
        BNE MA_CHK
        INC FR
MA_CHK:
        LDA ANIM
        EOR #1
        STA ANIM
        LDA FR
        CMP #10
        BCS MA_INV
        JMP DRAW_FM
MA_INV:
        JMP GAME_OVER

; erase 4 rows x 16 cols starting at FR/FC
ERASE_FM:
        LDA #0
        STA ROWC
EM_R:
        LDA FR
        CLC
        ADC ROWC
        LDX FC
        JSR SET_VADDR
        LDA #0
        LDX #16
EM_C:
        STA PPUDW
        DEX
        BNE EM_C
        INC ROWC
        LDA ROWC
        CMP #4
        BNE EM_R
        RTS

; draw alive aliens at FR/FC (every second column, animated glyph)
DRAW_FM:
        LDA #0
        STA ROWC
DF_R:
        LDA ROWC
        ASL A
        ASL A
        ASL A
        CLC
        ADC #<MASK
        STA PTRL
        LDA #>MASK
        ADC #0
        STA PTRH
        LDA FR
        CLC
        ADC ROWC
        LDX FC
        JSR SET_VADDR
        LDY #0
DF_C:
        LDA (PTRL),Y
        BEQ DF_Z
        LDA ROWC
        CLC
        ADC ANIM
        AND #1
        CLC
        ADC #T_ALIEN1
        JMP DF_P
DF_Z:
        LDA #0
DF_P:
        STA PPUDW
        LDA #0
        STA PPUDW
        INY
        CPY #8
        BNE DF_C
        INC ROWC
        LDA ROWC
        CMP #4
        BNE DF_R
        RTS

; ===========================================================================
; bullet
; ===========================================================================
BULLET_STEP:
        LDA BLY
        SEC
        SBC #4
        STA BLY
        CMP #24
        BCS BL_CHK
        LDA #0
        STA BACT
        RTS
BL_CHK:
        LDA BX
        LSR A
        LSR A
        LSR A
        STA WA                  ; col
        LDA BLY
        LSR A
        LSR A
        LSR A
        STA WB                  ; row
        SEC
        SBC FR
        BMI BL_MISS
        CMP #4
        BCS BL_MISS
        STA WC                  ; r
        LDA WA
        SEC
        SBC FC
        BMI BL_MISS
        CMP #15
        BCS BL_MISS
        TAX
        AND #1
        BNE BL_MISS
        TXA
        LSR A
        STA WD                  ; i
        ; idx = r * 8 + i
        LDA WC
        ASL A
        ASL A
        ASL A
        CLC
        ADC WD
        TAX
        LDA MASK,X
        BEQ BL_MISS
        ; ---- hit
        LDA #0
        STA MASK,X
        STA BACT
        DEC ALIVE
        ; clear the tile cell
        LDA FR
        CLC
        ADC WC
        STA WE
        LDA WD
        ASL A
        CLC
        ADC FC
        STA WF
        LDA WE
        LDX WF
        JSR SET_VADDR
        LDA #0
        STA PPUDW
        ; score by row: 30 / 20 / 10 / 10
        LDA WC
        BEQ BL_S30
        CMP #1
        BEQ BL_S20
        LDA #1
        JMP BL_ADD
BL_S30:
        LDA #3
        JMP BL_ADD
BL_S20:
        LDA #2
BL_ADD:
        JSR ADDSC
        JSR SFX_HIT
BL_MISS:
        RTS

; A = tens of points to add (BCD digit carry, capped at 9990)
ADDSC:
        CLC
        ADC SC1
        CMP #10
        BCC AS_ST
        SEC
        SBC #10
        STA SC1
        INC SC2
        LDA SC2
        CMP #10
        BNE AS_DONE
        LDA #0
        STA SC2
        INC SC3
        LDA SC3
        CMP #10
        BNE AS_DONE
        LDA #9
        STA SC3
        STA SC2
        STA SC1
        JMP AS_DONE
AS_ST:
        STA SC1
AS_DONE:
        LDA #1
        STA SCDL
        RTS

; ===========================================================================
; enemy bombs
; ===========================================================================
; picks a random-ish column, finds the lowest alive alien there and drops a
; bomb from it into the first free slot
ENEMY_FIRE:
        LDX #0
EF_SL:
        LDA BOMY,X
        CMP #$FF
        BEQ EF_SLOT
        INX
        CPX #3
        BNE EF_SL
        RTS
EF_SLOT:
        STX WE                  ; bomb slot
        ; no bombs from aliens standing on rows 9+ (they would spawn on the ship)
        LDA #8
        SEC
        SBC FR
        BMI EF_NONE
        CMP #4
        BCC EF_RMAX
        LDA #3
EF_RMAX:
        STA WC                  ; highest row index allowed
        LDA #0
        STA WF                  ; try counter
EF_TRY:
        LDA LFSR
        CLC
        ADC WF
        AND #7
        STA WD                  ; column index i
        LDA #8
        SEC
        SBC FR
        CMP #4
        BCC EF_R2
        LDA #3
EF_R2:
        STA WC                  ; row index r, scan bottom-up
EF_R:
        LDA WC
        ASL A
        ASL A
        ASL A
        CLC
        ADC WD
        TAX
        LDA MASK,X
        BNE EF_FOUND
        DEC WC
        LDA WC
        CMP #$FF
        BNE EF_R
        INC WF
        LDA WF
        CMP #8
        BNE EF_TRY
EF_NONE:
        RTS
EF_FOUND:
        LDA WD
        ASL A
        CLC
        ADC FC
        ASL A
        ASL A
        ASL A
        LDX WE
        STA BOMX,X
        LDA FR
        CLC
        ADC WC
        ASL A
        ASL A
        ASL A
        CLC
        ADC #8
        STA BOMY,X
        RTS

CLEAR_BOMBS:
        LDA #$FF
        LDX #0
CB_L:
        STA BOMY,X
        INX
        CPX #3
        BNE CB_L
        RTS

BOMBS_STEP:
        LDX #0
BS_L:
        LDA BOMY,X
        CMP #$FF
        BEQ BS_N
        CLC
        ADC BSPD
        CMP #112
        BCC BS_CHK
        LDA #$FF
        STA BOMY,X
        JMP BS_N
BS_CHK:
        STA BOMY,X
        LDA HITMR
        BNE BS_N
        LDA BOMY,X
        CMP #97
        BCC BS_N
        LDA BOMX,X
        CLC
        ADC #7
        SEC
        SBC SX
        BMI BS_N
        CMP #23
        BCS BS_N
        JMP PLAYER_HIT
BS_N:
        INX
        CPX #3
        BNE BS_L
        RTS

PLAYER_HIT:
        JSR CLEAR_BOMBS
        DEC LIVES
        LDA #1
        STA SCDL
        LDA #0
        STA BACT
        JSR SFX_BOOM
        LDA LIVES
        BEQ PH_OVER
        LDA #44
        STA HITMR
        RTS
PH_OVER:
        JMP GAME_OVER

GAME_OVER:
        LDA #0
        STA STMR
        STA HITMR
        STA BACT
        STA BCOOL
        JSR CLEAR_BOMBS
        JSR HIDE_ACT
        JSR SFX_OVER
        JSR SHOW_OVER
        LDA #2
        STA ST
        JMP MAINLOOP

; ===========================================================================
; sprites
; ===========================================================================
; PUT_SPR: writes WA (x), WB (y), WC (tile), flags 0 through OAMDT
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

HIDE_ALL:
        LDA #0
        STA OAMIX
        LDX #32
        JMP HIDE_N
HIDE_ACT:
        LDA #0
        STA OAMIX
        LDX #8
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
        ; sprite 0: ship left
        LDA SX
        STA WA
        LDA #PLAYER_Y
        STA WB
        LDA #0
        STA WC
        LDA HITMR
        BNE US_0
        LDA #T_SHIPL
        STA WC
US_0:
        JSR PUT_SPR
        ; sprite 1: ship right
        LDA SX
        CLC
        ADC #8
        STA WA
        LDA #0
        STA WC
        LDA HITMR
        BNE US_1
        LDA #T_SHIPR
        STA WC
US_1:
        JSR PUT_SPR
        ; sprites 2 and 3 stay hidden
        LDA #0
        STA WA
        LDA #$FF
        STA WB
        LDA #0
        STA WC
        JSR PUT_SPR
        JSR PUT_SPR
        ; sprite 4: bullet
        LDA BX
        STA WA
        LDA BLY
        STA WB
        LDA #0
        STA WC
        LDA BACT
        BEQ US_4
        LDA #T_BULLET
        STA WC
US_4:
        JSR PUT_SPR
        ; sprites 5..7: bombs
        LDX #0
US_BL:
        LDA BOMX,X
        STA WA
        LDA BOMY,X
        STA WB
        LDA #0
        STA WC
        LDA BOMY,X
        CMP #$FF
        BEQ US_BW
        LDA #T_BOMB
        STA WC
US_BW:
        JSR PUT_SPR
        INX
        CPX #3
        BNE US_BL
        RTS

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        JSR HIDE_ACT
        JSR DRAW_WALL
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
        ; "GALAX" row 4 col 7
        LDA #7
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_GALAX
        STA TXTPL
        LDA #>S_GALAX
        STA TXTPH
        JSR DRAW_TEXT
        ; alien strip row 8: cols 3,5,...,17 alternating glyphs
        LDA #8
        LDX #3
        JSR SET_VADDR
        LDY #0
ST_AL:
        TYA
        AND #1
        CLC
        ADC #T_ALIEN1
        STA PPUDW
        LDA #0
        STA PPUDW
        INY
        CPY #8
        BNE ST_AL
        ; "PRESS A" row 10 col 7
        LDA #7
        STA TXTC
        LDA #10
        STA TXTR
        LDA #<S_PRESS
        STA TXTPL
        LDA #>S_PRESS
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
        RTS

SHOW_BANNER:
        JSR CLEAR_MAP
        JSR DRAW_WALL
        JSR DRAW_STARS
        ; "wave" row 5 col 7
        LDA #7
        STA TXTC
        LDA #5
        STA TXTR
        LDA #<S_WAVE
        STA TXTPL
        LDA #>S_WAVE
        STA TXTPH
        JSR DRAW_TEXT
        ; digit row 5 col 12
        LDA #5
        LDX #12
        JSR SET_VADDR
        LDA WAVE
        CMP #10
        BCC SB_D
        LDA #9
SB_D:
        CLC
        ADC #T_DIG0
        STA PPUDW
        ; "get ready" row 7 col 5
        LDA #5
        STA TXTC
        LDA #7
        STA TXTR
        LDA #<S_READY
        STA TXTPL
        LDA #>S_READY
        STA TXTPH
        JSR DRAW_TEXT
        RTS

SHOW_OVER:
        JSR CLEAR_MAP
        JSR HIDE_ACT
        JSR DRAW_WALL
        ; "game over" row 3 col 5
        LDA #5
        STA TXTC
        LDA #3
        STA TXTR
        LDA #<S_OVER
        STA TXTPL
        LDA #>S_OVER
        STA TXTPH
        JSR DRAW_TEXT
        ; "score" row 6 col 6
        LDA #6
        STA TXTC
        LDA #6
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        ; digits row 6 cols 12..15
        LDA #6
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
        ; "press a" row 9 col 6
        LDA #6
        STA TXTC
        LDA #9
        STA TXTR
        LDA #<S_PRESSA
        STA TXTPL
        LDA #>S_PRESSA
        STA TXTPH
        JSR DRAW_TEXT
        RTS

; clears playfield, hides sprites, shows "wave n / get ready", ST = 3
SHOW_BANNER_STATE:
        LDA #0
        STA STMR
        STA BACT
        STA BCOOL
        STA HITMR
        STA SCDL
        STA FT
        JSR CLEAR_BOMBS
        JSR HIDE_ACT
        JSR SHOW_BANNER
        LDA #3
        STA ST
        RTS

START_GAME:
        LDA #0
        STA SC0
        STA SC1
        STA SC2
        STA SC3
        LDA #3
        STA LIVES
        LDA #1
        STA WAVE
        JMP SHOW_BANNER_STATE

START_WAVE:
        JSR CLEAR_MAP
        JSR DRAW_WALL
        JSR DRAW_STARS
        ; HUD labels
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
        ; wave parameters (clamped to 9 entries)
        LDA WAVE
        CMP #9
        BCC SW_W
        LDA #9
SW_W:
        SEC
        SBC #1
        TAX
        LDA MRCH_T,X
        STA MRCH
        LDA FIREV_T,X
        STA FIREV
        LDA BSPD_T,X
        STA BSPD
        ; formation reset
        LDA #2
        STA FC
        STA FR
        LDA #1
        STA MDIR
        LDA #0
        STA ANIM
        STA HITMR
        STA SWP
        LDA #32
        STA ALIVE
        LDX #0
        LDA #1
SW_M:
        STA MASK,X
        INX
        CPX #32
        BNE SW_M
        LDA MRCH
        STA MCNT
        LDA FIREV
        STA FT
        JSR DRAW_FM
        ; player
        LDA #72
        STA SX
        LDA #0
        STA BACT
        STA BCOOL
        STA BLY
        JSR CLEAR_BOMBS
        JSR DRAW_HUD
        JSR UPDATE_SPRITES
        LDA #1
        STA ST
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
SFX_SHOOT:
        LDA #1
        STA SFXD
        LDA #30
        LDX #10
        JMP SFX_PLAY
SFX_HIT:
        LDA #0
        STA SFXD
        LDA #70
        LDX #10
        JMP SFX_PLAY
SFX_WAVE:
        LDA #0
        STA SFXD
        LDA #100
        LDX #50
        JMP SFX_PLAY
SFX_BOOM:
        LDA #1
        STA SFXD
        LDA #20
        LDX #45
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

; base wall along row 14
DRAW_WALL:
        LDA #14
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA #T_BASE
DW_L:
        STA PPUDW
        DEX
        BNE DW_L
        RTS

; star field: pairs (col, row) from STARS, col 0 terminates
DRAW_STARS:
        LDA #<STARS
        STA PTRL
        LDA #>STARS
        STA PTRH
        LDY #0
DS_L:
        LDA (PTRL),Y
        BEQ DS_END
        TAX
        INY
        LDA (PTRL),Y
        JSR SET_VADDR
        LDA #T_STAR
        STA PPUDW
        INY
        JMP DS_L
DS_END:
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
S_GALAX:
        .asciiz 'GALAX'
S_PRESS:
        .asciiz 'PRESS A'
S_ATTR:
        .asciiz 'attract mode'
S_WAVE:
        .asciiz 'wave'
S_READY:
        .asciiz 'get ready'
S_OVER:
        .asciiz 'game over'
S_SCORE:
        .asciiz 'score'
S_LIVES:
        .asciiz 'lives'
S_PRESSA:
        .asciiz 'press a'

; stars: col,row pairs, col 0 terminates
STARS:
        .byte 2, 8, 7, 8, 13, 8, 17, 8
        .byte 4, 9, 10, 9, 15, 9
        .byte 1, 10, 8, 10, 12, 10, 18, 10
        .byte 3, 11, 6, 11, 14, 11, 16, 11
        .byte 5, 12, 11, 12, 17, 12
        .byte 0

; wave tuning per wave 1..9: march reload frames, enemy fire interval, bomb speed
MRCH_T:
        .byte 28, 24, 20, 17, 15, 13, 12, 11, 10
FIREV_T:
        .byte 80, 68, 56, 46, 40, 36, 32, 30, 30
BSPD_T:
        .byte 2, 2, 2, 3, 3, 3, 3, 3, 3

        .org $5700
; lead - pulse periods (24000 / (p + 1)), eighth notes = 12 frames
LEAD_N:
        .byte 54, 45, 35, 45, 54, 35, 26, 35
        .byte 68, 54, 45, 54, 68, 45, 33, 45
        .byte 60, 48, 40, 48, 60, 40, 30, 40
        .byte 72, 60, 48, 60, 72, 48, 35, 48
        .byte $FF
LEAD_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 144, 144, 72, 144, 144, 144, 72, 144
        .byte 182, 182, 90, 182, 182, 182, 90, 182
        .byte 162, 162, 80, 162, 162, 162, 80, 162
        .byte 193, 193, 96, 193, 193, 193, 96, 193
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
