; ===========================================================================
; SERPENT - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; Snake on a 20 x 15 tile screen framed by walls: eat apples to grow, score
; +10 each, the move timer drops from 7 to 6, 5, 4 and 3 frames per step as
; the apple count climbs. The snake lives on the tilemap (wall / body / head
; / apple tiles) with a 128-cell ring buffer in RAM ($0300 x, $0380 y).
; Title screen, game-over screen with score and apple count, 3-channel
; music loop and CH2 sound effects.
;
; joypad: bit0 left, bit1 right, bit2 up, bit3 down, bit4 A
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
DIR   = $00
NDIR  = $01
TICKC = $02
TICKR = $03
LEN   = $04
HDI   = $05
TLI   = $06
APPLES= $07
SC0   = $08
SC1   = $09
SC2   = $0A
SC3   = $0B
ST    = $0C
STMR  = $0D
SCDL  = $0E
JOYV  = $0F
HX    = $10
HY    = $11
ACOL  = $12
AROW  = $13
LFSR  = $14
AP0   = $15
AP1   = $16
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
ROWC  = $2E

; ---- snake ring buffer (128 cells) ----------------------------------------
SQX   = $0300
SQY   = $0380

; ---- tile indices ---------------------------------------------------------
T_WALL  = 1
T_BODY  = 2
T_HEAD  = 3
T_APPLE = 4
T_DIG0  = 5
T_LET0  = 15
T_MLET0 = 41
T_DASH  = 67
T_EXCL  = 68

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        ; hide all 32 sprites
        LDA #0
        STA OAMIX
        LDX #32
RS_HIDE:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        DEX
        BNE RS_HIDE

        ; upload 69 tiles (1104 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #69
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
        STA DIR
        STA NDIR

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
        LDA JOYV
        AND #$04
        BEQ DP_NU
        LDA #3
        JSR TRY_DIR
DP_NU:
        LDA JOYV
        AND #$08
        BEQ DP_ND
        LDA #1
        JSR TRY_DIR
DP_ND:
        LDA JOYV
        AND #$01
        BEQ DP_NL
        LDA #2
        JSR TRY_DIR
DP_NL:
        LDA JOYV
        AND #$02
        BEQ DP_NR
        LDA #0
        JSR TRY_DIR
DP_NR:
        DEC TICKC
        BNE DP_HUD
        LDA TICKR
        STA TICKC
        JSR STEP_SNAKE
DP_HUD:
        LDA SCDL
        BEQ DP_END
        LDA #0
        STA SCDL
        JSR DRAW_HUD
DP_END:
        JMP MAINLOOP

; A = candidate direction; rejected if it is the reverse of DIR
TRY_DIR:
        STA WB
        LDA DIR
        EOR #2
        CMP WB
        BEQ TRY_NO
        LDA WB
        STA NDIR
TRY_NO:
        RTS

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
; snake logic
; ===========================================================================
STEP_SNAKE:
        LDA NDIR
        STA DIR
        LDX HDI
        LDA SQX,X
        STA HX
        LDA SQY,X
        STA HY
        LDA DIR
        BEQ SS_R
        CMP #1
        BEQ SS_D
        CMP #2
        BEQ SS_L
        DEC HY
        JMP SS_CHK
SS_R:
        INC HX
        JMP SS_CHK
SS_L:
        DEC HX
        JMP SS_CHK
SS_D:
        INC HY
SS_CHK:
        LDA HY
        LDX HX
        JSR GET_TILE
        BEQ SS_MOVE
        CMP #T_APPLE
        BEQ SS_EAT
        JMP SNAKE_DIE
SS_MOVE:
        JSR ADV_HEAD
        ; erase the tail cell and advance the tail index
        LDX TLI
        LDA SQY,X
        STA WA
        LDA SQX,X
        STA WB
        LDA #0
        STA TVAL
        LDA WA
        LDX WB
        JSR PUT_TILE
        LDA TLI
        CLC
        ADC #1
        AND #127
        STA TLI
        RTS
SS_EAT:
        JSR ADV_HEAD
        JSR SCORE10
        JSR SFX_EAT
        INC LEN
        INC APPLES
        INC AP0
        LDA AP0
        CMP #10
        BNE SS_NA
        LDA #0
        STA AP0
        INC AP1
SS_NA:
        ; speed up at 3, 6, 9 and 12 apples
        LDA APPLES
        CMP #3
        BNE SS_S1
        LDA #6
        STA TICKR
SS_S1:
        LDA APPLES
        CMP #6
        BNE SS_S2
        LDA #5
        STA TICKR
SS_S2:
        LDA APPLES
        CMP #9
        BNE SS_S3
        LDA #4
        STA TICKR
SS_S3:
        LDA APPLES
        CMP #12
        BNE SS_S4
        LDA #3
        STA TICKR
SS_S4:
        JMP SPAWN_APPLE

; turns the old head cell into body, draws the new head at (HY,HX), moves HDI
ADV_HEAD:
        LDX HDI
        LDA SQY,X
        STA WA
        LDA SQX,X
        STA WB
        LDA #T_BODY
        STA TVAL
        LDA WA
        LDX WB
        JSR PUT_TILE
        LDA #T_HEAD
        STA TVAL
        LDA HY
        LDX HX
        JSR PUT_TILE
        LDA HDI
        CLC
        ADC #1
        AND #127
        STA HDI
        TAX
        LDA HX
        STA SQX,X
        LDA HY
        STA SQY,X
        RTS

SNAKE_DIE:
        LDA #2
        STA ST
        LDA #0
        STA STMR
        JSR SFX_LOSE
        JSR SHOW_GAMEOVER
        LDA #0
        STA SCDL
        RTS

; picks a random free cell for the apple (col 1..18, row 2..13)
SPAWN_APPLE:
        JSR LFSR_STEP
        LDA LFSR
SA_M1:
        CMP #18
        BCC SA_M1D
        SEC
        SBC #18
        JMP SA_M1
SA_M1D:
        CLC
        ADC #1
        STA ACOL
        JSR LFSR_STEP
        LDA LFSR
SA_M2:
        CMP #12
        BCC SA_M2D
        SEC
        SBC #12
        JMP SA_M2
SA_M2D:
        CLC
        ADC #2
        STA AROW
        LDA AROW
        LDX ACOL
        JSR GET_TILE
        BNE SPAWN_APPLE
        LDA #T_APPLE
        STA TVAL
        LDA AROW
        LDX ACOL
        JSR PUT_TILE
        RTS

; 8-bit shift LFSR, taps $B4 (cycle 255)
LFSR_STEP:
        LDA LFSR
        LSR A
        BCC LS_NO
        EOR #$B4
LS_NO:
        STA LFSR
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

SFX_PLAY:
        STA SND2P
        STX SFXC
        LDA #$8F
        STA SND2C
        RTS
SFX_EAT:
        LDA #0
        STA SFXD
        LDA #58
        LDX #9
        JMP SFX_PLAY
SFX_LOSE:
        LDA #1
        STA SFXD
        LDA #30
        LDX #44
        JMP SFX_PLAY

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        JSR DRAW_WALLS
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
        ; "SERPENT" row 4 col 6
        LDA #6
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_SERP
        STA TXTPL
        LDA #>S_SERP
        STA TXTPH
        JSR DRAW_TEXT
        ; decor row 7 cols 6..11: body tiles only (the attract bot keys on the
        ; head and apple tiles, so they must not appear on a menu screen)
        LDA #7
        LDX #6
        JSR SET_VADDR
        LDA #T_BODY
        STA PPUDW
        STA PPUDW
        LDA #0
        STA PPUDW
        LDA #T_BODY
        STA PPUDW
        STA PPUDW
        STA PPUDW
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

SHOW_GAMEOVER:
        JSR CLEAR_MAP
        JSR DRAW_WALLS
        ; "GAME OVER" row 4 col 6
        LDA #6
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_OVER
        STA TXTPL
        LDA #>S_OVER
        STA TXTPH
        JSR DRAW_TEXT
        ; "score" row 6 col 5
        LDA #5
        STA TXTC
        LDA #6
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        ; score digits row 6 cols 11..14
        LDA #6
        LDX #11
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
        ; "apples" row 8 col 4
        LDA #4
        STA TXTC
        LDA #8
        STA TXTR
        LDA #<S_APPLES
        STA TXTPL
        LDA #>S_APPLES
        STA TXTPH
        JSR DRAW_TEXT
        ; apple count row 8 cols 11..12
        LDA #8
        LDX #11
        JSR SET_VADDR
        LDA AP1
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA AP0
        CLC
        ADC #T_DIG0
        STA PPUDW
        ; "press a" row 10 col 7
        LDA #7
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
        STA APPLES
        STA AP0
        STA AP1
        STA STMR
        STA DIR
        STA NDIR
        LDA #1
        STA SCDL
        LDA #7
        STA TICKR
        STA TICKC
        LDA #$5A
        STA LFSR
        JSR CLEAR_MAP
        JSR DRAW_WALLS
        ; initial snake: (7,7) (8,7) (9,7), head at (9,7)
        LDA #7
        STA SQX
        STA SQY
        LDA #8
        STA SQX+1
        LDA #7
        STA SQY+1
        LDA #9
        STA SQX+2
        LDA #7
        STA SQY+2
        LDA #3
        STA LEN
        LDA #2
        STA HDI
        LDA #0
        STA TLI
        LDA #7
        LDX #7
        JSR SET_VADDR
        LDA #T_BODY
        STA PPUDW
        STA PPUDW
        LDA #T_HEAD
        STA PPUDW
        JSR SPAWN_APPLE
        JSR DRAW_HUD
        LDA #1
        STA ST
        RTS

; ===========================================================================
; playfield helpers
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

; wall frame: rows 1 and 14 full width, columns 0 and 19 for rows 2..13
DRAW_WALLS:
        LDA #1
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA #T_WALL
DW_T:
        STA PPUDW
        DEX
        BNE DW_T
        LDA #14
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA #T_WALL
DW_B:
        STA PPUDW
        DEX
        BNE DW_B
        LDA #2
        STA ROWC
DW_S:
        LDA ROWC
        LDX #0
        JSR SET_VADDR
        LDA #T_WALL
        STA PPUDW
        LDA ROWC
        LDX #19
        JSR SET_VADDR
        LDA #T_WALL
        STA PPUDW
        INC ROWC
        LDA ROWC
        CMP #14
        BNE DW_S
        RTS

; score row 0 cols 1..4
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

; ===========================================================================
; DATA
; ===========================================================================
        .org $5000
TILES:
;@@TILES@@

        .org $5600
S_BLOOD:
        .asciiz 'blood-8'
S_SERP:
        .asciiz 'SERPENT'
S_ATTR:
        .asciiz 'attract mode'
S_PRESS:
        .asciiz 'PRESS A'
S_OVER:
        .asciiz 'GAME OVER'
S_SCORE:
        .asciiz 'score'
S_APPLES:
        .asciiz 'apples'
S_PRESSA:
        .asciiz 'press a'

        .org $5700
; lead - pulse periods (24000 / (p + 1)), eighth notes = 12 frames
LEAD_N:
        .byte 54, 45, 36, 45, 54, 45, 36, 30
        .byte 36, 40, 45, 48, 54, 0, 54, 0
        .byte 48, 45, 40, 45, 48, 45, 40, 36
        .byte 45, 40, 36, 32, 40, 0, 40, 0
        .byte $FF
LEAD_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 144, 144, 96, 144, 144, 144, 96, 144
        .byte 182, 182, 121, 182, 182, 182, 121, 182
        .byte 121, 121, 81, 121, 121, 121, 81, 121
        .byte 194, 194, 96, 194, 194, 194, 96, 194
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
