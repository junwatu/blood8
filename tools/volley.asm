; ===========================================================================
; VOLLEY - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; Pong on a framed court: left paddle on the joypad (up / down), right paddle
; driven by the console, ball bounces off the rails and the paddle ends,
; hit offset picks the return angle, first to 7 points wins. Title, win and
; score screens, 3-channel music loop and CH2 sound effects.
;
; sprites: 0/1 left paddle top/bottom (x=8), 2/3 right paddle (x=144),
;          4 ball.
; joypad: bit2 up, bit3 down, bit4 A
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
BX    = $00
BY    = $01
VX    = $02
VY    = $03
P1Y   = $04
P2Y   = $05
S1    = $06
S2    = $07
ST    = $08
STMR  = $09
SCDL  = $0A
JOYV  = $0B
SERVE = $0C
SERT  = $0D
SERVD = $0E
CBY   = $0F
REL   = $10
AIT   = $11
T0    = $12
T1    = $13
T2    = $14
T3    = $15
TXTC  = $16
TXTR  = $17
TXTPL = $18
TXTPH = $19
TVAL  = $1A
PTRL  = $1B
PTRH  = $1C
M1IDX = $1D
M1CNT = $1E
M3IDX = $1F
M3CNT = $20
M4IDX = $21
M4CNT = $22
SFXC  = $23
SFXD  = $24
WA    = $25
WB    = $26
WC    = $27
WD    = $28
WWIN  = $29
ROWC  = $2A
AIC   = $2B

; ---- tile indices ---------------------------------------------------------
T_NET   = 1
T_RAIL  = 2
T_PADT  = 3
T_PADB  = 4
T_BALL  = 5
T_DIG0  = 6
T_LET0  = 16
T_MLET0 = 42
T_DASH  = 68
T_EXCL  = 69

; CPU paddle: it drifts to centre while the ball is on the player's side (or
; before BX >= AI_REACT) and then chases the ball's current y at AI_STEP px a
; frame. Because a steep ball moves 2 px a frame vertically, the 1 px CPU can
; be outrun - that is what makes points possible. AIERR (table at $5600,
; indexed by (frame counter >> 5) & 3) shifts its contact point +-10 px so
; returns vary between flat, steep up and steep down.
AI_REACT = 96          ; tune:react
AI_STEP  = 1           ; tune:step

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        JSR HIDE5
        ; upload 70 tiles (1120 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #70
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
        JMP DO_WIN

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
        ; left paddle: up / down at 3 px per frame, y in 16..96
        LDA JOYV
        AND #$04
        BEQ DPL_ND
        LDA P1Y
        CMP #19
        BCC DPL_ND
        SEC
        SBC #3
        STA P1Y
DPL_ND:
        LDA JOYV
        AND #$08
        BEQ DPL_MV
        LDA P1Y
        CMP #94
        BCS DPL_MV
        CLC
        ADC #3
        STA P1Y
DPL_MV:
        JSR UPDATE_AI
        LDA SERVE
        BEQ DPL_BALL
        JSR SERVE_TICK
        JMP DPL_AFTER
DPL_BALL:
        JSR BALL_MOVE
DPL_AFTER:
        LDA ST
        CMP #1
        BNE DPL_NS
        JSR UPDATE_SPRITES
        LDA SCDL
        BEQ DPL_NS
        LDA #0
        STA SCDL
        JSR DRAW_HUD
DPL_NS:
        JMP MAINLOOP

; ===========================================================================
; STATE 2 - WIN SCREEN
; ===========================================================================
DO_WIN:
        INC STMR
        LDA STMR
        CMP #90
        BCC DW_END
        LDA JOYV
        AND #$50
        BEQ DW_END
        JSR SHOW_TITLE
        LDA #0
        STA ST
        STA STMR
DW_END:
        JMP MAINLOOP

; ===========================================================================
; ball and paddles
; ===========================================================================
FLIP_VY:
        LDA #0
        SEC
        SBC VY
        STA VY
        RTS

RESET_BALL:
        LDA #76
        STA BX
        LDA #56
        STA BY
        LDA #0
        STA VX
        STA VY
        LDA #1
        STA SERVE
        LDA #45
        STA SERT
        RTS

; counts the serve pause down; launches the ball when it expires
SERVE_TICK:
        LDA #76
        STA BX
        LDA #56
        STA BY
        LDA #0
        STA VX
        STA VY
        DEC SERT
        BNE SV_END
        LDA #0
        STA SERVE
        LDA SERVD
        BNE SV_R
        LDA #$FE
        STA VX
        LDA #$FF
        STA VY
        RTS
SV_R:
        LDA #2
        STA VX
        LDA #1
        STA VY
SV_END:
        RTS

; CPU paddle: track the ball after it crosses AI_REACT, else drift to centre.
; AIC counts frames; its bits 5-6 pick a slow error wave (-5, 0, +5, 0) that
; nudges the CPU's aim so returns vary and sharp shots can beat it.
UPDATE_AI:
        INC AIC
        LDA #52
        STA AIT
        LDA VX
        BEQ UA_MOVE
        BMI UA_MOVE
        LDA BX
        CMP #AI_REACT
        BCC UA_MOVE
        LDA AIC
        AND #96
        LSR A
        LSR A
        LSR A
        LSR A
        LSR A
        TAX
        LDA AIERR,X
        CLC
        ADC BY
        SEC
        SBC #4
        STA AIT
UA_MOVE:
        LDA P2Y
        CMP AIT
        BEQ UA_DONE
        BCC UA_DN
        LDA P2Y
        CMP #18
        BCC UA_DONE
        SEC
        SBC #AI_STEP
        STA P2Y
        JMP UA_DONE
UA_DN:
        LDA P2Y
        CMP #96
        BCS UA_DONE
        CLC
        ADC #AI_STEP
        STA P2Y
UA_DONE:
        RTS

; WA = paddle top y; sets VY from where the ball struck the paddle:
; WB = BY - padY  ->  WB <= 0: -2, 1..3: -1, 4..6: +1, >= 7: +2
PADDLE_VY:
        LDA BY
        SEC
        SBC WA
        STA WB
        SEC
        SBC #1
        BMI PB_M2
        LDA WB
        CMP #4
        BCC PB_M1
        CMP #7
        BCC PB_P1
        LDA #2
        STA VY
        RTS
PB_M2:
        LDA #$FE
        STA VY
        RTS
PB_M1:
        LDA #$FF
        STA VY
        RTS
PB_P1:
        LDA #1
        STA VY
        RTS

BALL_MOVE:
        LDA VX
        BMI BM_LEFT
        ; ---------- moving right ----------
        LDA BX
        CLC
        ADC #2
        STA T1
        CMP #137
        BCC BM_RSTORE
        CMP #152
        BCC BM_RYCHK
        JMP BM_POINT1
BM_RYCHK:
        ; right paddle y overlap?  (BY+8 > P2Y and BY < P2Y+16)
        LDA BY
        CLC
        ADC #8
        CMP P2Y
        BCC BM_RSTORE
        BEQ BM_RSTORE
        LDA P2Y
        CLC
        ADC #16
        CMP BY
        BCC BM_RSTORE
        BEQ BM_RSTORE
        LDA #136
        STA BX
        LDA #$FE
        STA VX
        LDA P2Y
        STA WA
        JSR PADDLE_VY
        JSR SFX_HIT
        JMP BM_Y
BM_RSTORE:
        LDA T1
        STA BX
        JMP BM_Y
BM_LEFT:
        ; ---------- moving left ----------
        LDA BX
        CLC
        ADC VX
        STA T1
        CMP #16
        BCS BM_LSTORE
        CMP #2
        BCS BM_LYCHK
        JMP BM_POINT2
BM_LYCHK:
        ; left paddle y overlap?  (BY+8 > P1Y and BY < P1Y+16)
        LDA BY
        CLC
        ADC #8
        CMP P1Y
        BCC BM_LSTORE
        BEQ BM_LSTORE
        LDA P1Y
        CLC
        ADC #16
        CMP BY
        BCC BM_LSTORE
        BEQ BM_LSTORE
        LDA #16
        STA BX
        LDA #2
        STA VX
        LDA P1Y
        STA WA
        JSR PADDLE_VY
        JSR SFX_HIT
        JMP BM_Y
BM_LSTORE:
        LDA T1
        STA BX
BM_Y:
        ; ---------- rails ----------
        LDA BY
        CLC
        ADC VY
        STA CBY
        CMP #16
        BCS BM_YB
        LDA #16
        STA CBY
        JSR FLIP_VY
        JSR SFX_WALL
        JMP BM_YST
BM_YB:
        CMP #105
        BCC BM_YST
        LDA #104
        STA CBY
        JSR FLIP_VY
        JSR SFX_WALL
BM_YST:
        LDA CBY
        STA BY
        RTS

; the ball got past the right paddle: player scores
BM_POINT1:
        INC S1
        LDA #1
        STA SCDL
        JSR SFX_HIT
        LDA S1
        CMP #7
        BCC BP1_SERVE
        LDA #1
        STA WWIN
        JMP WIN_GAME
BP1_SERVE:
        LDA #1
        STA SERVD
        JSR RESET_BALL
        RTS

; the ball got past the left paddle: CPU scores
BM_POINT2:
        INC S2
        LDA #1
        STA SCDL
        JSR SFX_POINT
        LDA S2
        CMP #7
        BCC BP2_SERVE
        LDA #2
        STA WWIN
        JMP WIN_GAME
BP2_SERVE:
        LDA #0
        STA SERVD
        JSR RESET_BALL
        RTS

WIN_GAME:
        LDA #2
        STA ST
        LDA #0
        STA STMR
        STA SERVE
        JSR SFX_WIN
        JSR SHOW_WIN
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
SFX_HIT:
        LDA #0
        STA SFXD
        LDA #130
        LDX #10
        JMP SFX_PLAY
SFX_WALL:
        LDA #0
        STA SFXD
        LDA #170
        LDX #8
        JMP SFX_PLAY
SFX_POINT:
        LDA #1
        STA SFXD
        LDA #36
        LDX #30
        JMP SFX_PLAY
SFX_WIN:
        LDA #0
        STA SFXD
        LDA #90
        LDX #56
        JMP SFX_PLAY

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        JSR DRAW_COURT
        JSR HIDE5
        ; "blood-8" row 3 col 6
        LDA #6
        STA TXTC
        LDA #3
        STA TXTR
        LDA #<S_BLOOD
        STA TXTPL
        LDA #>S_BLOOD
        STA TXTPH
        JSR DRAW_TEXT
        ; "VOLLEY" row 5 col 7
        LDA #7
        STA TXTC
        LDA #5
        STA TXTR
        LDA #<S_VOLLEY
        STA TXTPL
        LDA #>S_VOLLEY
        STA TXTPH
        JSR DRAW_TEXT
        ; "first to 7" row 8 col 5
        LDA #5
        STA TXTC
        LDA #8
        STA TXTR
        LDA #<S_FIRST
        STA TXTPL
        LDA #>S_FIRST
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

SHOW_WIN:
        JSR CLEAR_MAP
        JSR DRAW_COURT
        JSR HIDE5
        ; "you win" / "cpu wins" row 4 col 6
        LDA WWIN
        CMP #1
        BNE SW_CPU
        LDA #<S_YOU
        STA TXTPL
        LDA #>S_YOU
        STA TXTPH
        JMP SW_TXT
SW_CPU:
        LDA #<S_CPU
        STA TXTPL
        LDA #>S_CPU
        STA TXTPH
SW_TXT:
        LDA #6
        STA TXTC
        LDA #4
        STA TXTR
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
        ; "p - c" row 8 cols 6..10
        LDA #8
        LDX #6
        JSR SET_VADDR
        LDA S1
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA #0
        STA PPUDW
        LDA #T_DASH
        STA PPUDW
        LDA #0
        STA PPUDW
        LDA S2
        CLC
        ADC #T_DIG0
        STA PPUDW
        ; "press a" row 11 col 7
        LDA #7
        STA TXTC
        LDA #11
        STA TXTR
        LDA #<S_PRESSA
        STA TXTPL
        LDA #>S_PRESSA
        STA TXTPH
        JSR DRAW_TEXT
        RTS

START_GAME:
        LDA #0
        STA S1
        STA S2
        STA STMR
        STA SERVD
        LDA #52
        STA P1Y
        STA P2Y
        LDA #1
        STA SCDL
        JSR CLEAR_MAP
        JSR DRAW_COURT
        JSR RESET_BALL
        JSR UPDATE_SPRITES
        JSR DRAW_HUD
        LDA #1
        STA ST
        RTS

; ===========================================================================
; sprites and helpers
; ===========================================================================
HIDE5:
        LDA #0
        STA OAMIX
        LDX #5
H5_LP:
        LDA #0
        STA OAMDT
        LDA #$FF
        STA OAMDT
        LDA #0
        STA OAMDT
        STA OAMDT
        DEX
        BNE H5_LP
        RTS

UPDATE_SPRITES:
        LDA #0
        STA OAMIX
        ; sprite 0: left paddle cap
        LDA #8
        STA OAMDT
        LDA P1Y
        STA OAMDT
        LDA #T_PADT
        STA OAMDT
        LDA #0
        STA OAMDT
        ; sprite 1: left paddle foot
        LDA #8
        STA OAMDT
        LDA P1Y
        CLC
        ADC #8
        STA OAMDT
        LDA #T_PADB
        STA OAMDT
        LDA #0
        STA OAMDT
        ; sprite 2: right paddle cap
        LDA #144
        STA OAMDT
        LDA P2Y
        STA OAMDT
        LDA #T_PADT
        STA OAMDT
        LDA #0
        STA OAMDT
        ; sprite 3: right paddle foot
        LDA #144
        STA OAMDT
        LDA P2Y
        CLC
        ADC #8
        STA OAMDT
        LDA #T_PADB
        STA OAMDT
        LDA #0
        STA OAMDT
        ; sprite 4: ball
        LDA BX
        STA OAMDT
        LDA BY
        STA OAMDT
        LDA #T_BALL
        STA OAMDT
        LDA #0
        STA OAMDT
        RTS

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

; rails on rows 1 and 14, dashed net down column 10
DRAW_COURT:
        LDA #1
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA #T_RAIL
DC_T:
        STA PPUDW
        DEX
        BNE DC_T
        LDA #14
        LDX #0
        JSR SET_VADDR
        LDX #20
        LDA #T_RAIL
DC_B:
        STA PPUDW
        DEX
        BNE DC_B
        LDA #2
        STA ROWC
DC_N:
        LDA ROWC
        LDX #10
        JSR SET_VADDR
        LDA #T_NET
        STA PPUDW
        INC ROWC
        LDA ROWC
        CMP #14
        BNE DC_N
        RTS

; score row 0: player digit at col 5, CPU digit at col 14
DRAW_HUD:
        LDA #0
        LDX #5
        JSR SET_VADDR
        LDA S1
        CLC
        ADC #T_DIG0
        STA PPUDW
        LDA #0
        LDX #14
        JSR SET_VADDR
        LDA S2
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
S_VOLLEY:
        .asciiz 'VOLLEY'
S_FIRST:
        .asciiz 'first to 7'
S_ATTR:
        .asciiz 'attract mode'
S_PRESS:
        .asciiz 'PRESS A'
S_YOU:
        .asciiz 'you win'
S_CPU:
        .asciiz 'cpu wins'
S_SCORE:
        .asciiz 'score'
S_PRESSA:
        .asciiz 'press a'

; CPU aim error wave (-5, 0, +5, 0), indexed by (AIC >> 5) & 3
AIERR:
        .byte 246, 0, 10, 0   ; tune:err

        .org $5700
; lead - pulse periods (24000 / (p + 1)), eighth notes = 12 frames
LEAD_N:
        .byte 60, 48, 40, 48, 60, 48, 40, 30
        .byte 36, 40, 48, 40, 36, 0, 40, 0
        .byte 45, 36, 30, 36, 45, 36, 30, 26
        .byte 40, 48, 54, 48, 60, 0, 60, 0
        .byte $FF
LEAD_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 162, 162, 81, 162, 162, 162, 81, 162
        .byte 193, 193, 128, 193, 193, 193, 128, 193
        .byte 121, 121, 81, 121, 121, 121, 81, 121
        .byte 217, 217, 144, 217, 162, 162, 108, 162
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
