; ===========================================================================
; COMMANDO - a BLOOD-8 cartridge (cartridge source for the BLOOD-8 assembler)
;
; Side-scrolling run-and-gun. The player (sprites 0/1, 8 x 16 px) runs, jumps
; and shoots left/right/up through a 250-column stage stored in ROM at $6900
; (14 tile rows per column, rows 1..14). The tilemap is a 14 x 20 shadow
; buffer at $0400; when the runner passes x = 96 the map shifts one column
; left and the next column streams in from ROM.
;
; Tiles 1/2/4/5 are solid, 3 is a one-way platform (land on it, jump through
; it, bullets pass). Enemies are soldiers (walk left, 100 pts) and gunners
; (stationary, 200 pts), spawned from the table at ENTAB as their column
; enters the screen. Player bullets: 3 slots (sprites 2..4), enemy bullets:
; 4 slots (sprites 13..16), enemies: 8 slots (sprites 5..12). 3 lives,
; 45-frame death pause, invulnerability blink-less grace of 60 frames.
; Reaching the fortress on the last screen ends the mission: +500 bonus.
;
; joypad: bit0 left, bit1 right, bit2 up (aim up), bit4 A (jump), bit5 B (fire)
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
VY    = $02
GCNT  = $03
FACING= $04
ONG   = $05
COOL  = $06
ST    = $07
STMR  = $08
SCDL  = $09
JOYV  = $0A
LIVES = $0B
CAM   = $0C
HITMR = $0D
PAUSE = $0E
SPW   = $0F
EFIRT = $10
ANIM  = $11
T0    = $12
T1    = $13
T2    = $14
T3    = $15
TXTC  = $16
TXTR  = $17
TXTPL = $18
TXTPH = $19
PTRL  = $1A
PTRH  = $1B
M1IDX = $1C
M1CNT = $1D
M3IDX = $1E
M3CNT = $1F
M4IDX = $20
M4CNT = $21
SFXC  = $22
SFXD  = $23
WA    = $24
WB    = $25
WC    = $26
WD    = $27
WE    = $28
WF    = $29
ROWC  = $2A
SC0   = $2B
SC1   = $2C
SC2   = $2D
SC3   = $2E
LVLL  = $30
LVLH  = $31
K0    = $32
K1    = $33
K2    = $34
K3    = $35
K4    = $36
K5    = $37
K6    = $38
K7    = $39

; ---- RAM ------------------------------------------------------------------
EACT  = $0300            ; 8 enemy slots: 0 free, 1 soldier, 2 gunner, 3 boom
EX    = $0308            ; 8 enemy x
EY    = $0310            ; 8 enemy y
ETM   = $0318            ; 8 explosion timers
BACT  = $0320            ; 3 player bullets active
BX    = $0323            ; 3 player bullet x
BY    = $0326            ; 3 player bullet y
BVX   = $0329            ; 3 player bullet dx (signed)
BVY   = $032C            ; 3 player bullet dy (signed)
FBA   = $032F            ; 4 enemy bullets active
FBX   = $0333            ; 4 enemy bullet x
FBY   = $0337            ; 4 enemy bullet y
MAPBUF = $0400           ; 14 x 20 shadow tilemap (row 0 of buffer = map row 1)

; ---- constants ------------------------------------------------------------
NC       = 250
CAM_MAX  = 230

T_GT     = 1
T_GF     = 2
T_PLAT   = 3
T_BLOCK  = 4
T_GATE   = 5
T_PHEAD  = 6
T_PBODY1 = 7
T_PBODY2 = 8
T_PJUMP  = 9
T_PBULLET = 10
T_EBULLET = 11
T_SOL1   = 12
T_SOL2   = 13
T_GUN    = 14
T_EX1    = 15
T_EX2    = 16
T_TREE   = 17
T_DIG0   = 18
T_LET0   = 28
T_MLET0  = 54
T_DASH   = 80
T_EXCL   = 81

START_X  = 24
START_Y  = 88
GROUND_Y = 104

; ===========================================================================
; RESET
; ===========================================================================
        .org $4000
RESET:
        JSR HIDE_ALL
        ; upload 82 tiles (1312 bytes) to VRAM $0000
        LDA #<TILES
        STA PTRL
        LDA #>TILES
        STA PTRH
        LDA #0
        STA PPUAL
        STA PPUAH
        LDX #82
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
        STA ANIM

; ===========================================================================
; MAIN LOOP - one pass per console frame
; ===========================================================================
MAINLOOP:
        WAI
        LDA JOY
        STA JOYV
        JSR AUDIO_TICK
        INC ANIM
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
        CMP #3
        BNE MN_4
        JMP DO_OVER
MN_4:
        JMP MAINLOOP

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
; STATES 2 / 3 - GAME OVER / MISSION COMPLETE: wait for A, back to title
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
        LDA HITMR
        BEQ PL_NH
        DEC HITMR
PL_NH:
        LDA PAUSE
        BEQ PL_ACT
        DEC PAUSE
        BEQ PL_RES
        JMP PL_TAIL
PL_RES:
        JSR RESPAWN
        JMP PL_TAIL
PL_ACT:
        ; ---- horizontal input
        LDA JOYV
        AND #$01
        BEQ PL_NL
        JSR MOVE_L
PL_NL:
        LDA JOYV
        AND #$02
        BEQ PL_NR
        JSR MOVE_R
PL_NR:
        ; ---- jump (A) + gravity + vertical move
        LDA JOYV
        AND #$10
        BEQ PL_NOJ
        LDA ONG
        BEQ PL_NOJ
        LDA #$FC
        STA VY
        LDA #0
        STA ONG
        LDA #3
        STA GCNT
        JSR SFX_JUMP
PL_NOJ:
        DEC GCNT
        BNE PL_VERT
        LDA #3
        STA GCNT
        LDA VY
        CMP #4
        BEQ PL_VERT
        INC VY
PL_VERT:
        LDA VY
        BEQ PL_VDONE
        BMI PL_VUP
        ; ---- falling
        LDA PY
        CLC
        ADC VY
        STA PY
        CLC
        ADC #16
        CMP #120
        BCC PL_NPIT
        JMP PL_PIT
PL_NPIT:
        LSR A
        LSR A
        LSR A
        STA WD
        JSR CHECK_FLOOR
        BCS PL_LAND
        LDA #0
        STA ONG
        JMP PL_VDONE
PL_LAND:
        LDA WD
        ASL A
        ASL A
        ASL A
        SEC
        SBC #16
        STA PY
        LDA #0
        STA VY
        LDA #3
        STA GCNT
        LDA #1
        STA ONG
        JMP PL_VDONE
PL_VUP:
        LDA PY
        CLC
        ADC VY
        STA PY
        BMI PL_VFIX
        LSR A
        LSR A
        LSR A
        STA WD
        JSR CHECK_HEAD
        BCC PL_VDONE
        LDA WD
        CLC
        ADC #1
        ASL A
        ASL A
        ASL A
        STA PY
        LDA #0
        STA VY
        JMP PL_VDONE
PL_VFIX:
        LDA #0
        STA PY
        STA VY
PL_VDONE:
        ; ---- scroll when the runner passes x = 96
        LDA PX
        CMP #96
        BCC PL_NOSC
        LDA CAM
        CMP #CAM_MAX
        BCS PL_NOSC
        JSR SCROLL
PL_NOSC:
        ; ---- fire (B, or hold up to aim up)
        LDA COOL
        BEQ PL_CF
        DEC COOL
PL_CF:
        LDA JOYV
        AND #$20
        BEQ PL_AF
        LDA COOL
        BNE PL_AF
        JSR FIRE
PL_AF:
        JSR PB_UPDATE
        JSR EN_UPDATE
        DEC EFIRT
        BNE PL_EFD
        LDA #50
        STA EFIRT
        JSR ENEMY_FIRE
PL_EFD:
        JSR FB_UPDATE
        JSR SPAWN_CHECK
        ; ---- mission complete?
        LDA CAM
        CMP #CAM_MAX
        BNE PL_GO
        LDA PX
        CMP #100
        BCC PL_GO
        JMP MISSION_DONE
PL_GO:
        JMP PL_TAIL
PL_PIT:
        JMP PLAYER_FALL
PL_TAIL:
        JSR UPDATE_SPRITES
        LDA SCDL
        BEQ PL_DONE
        LDA #0
        STA SCDL
        JSR DRAW_HUD
PL_DONE:
        JMP MAINLOOP

; ===========================================================================
; player horizontal movement (2 px a frame, x 4..152, solid walls block)
; ===========================================================================
MOVE_L:
        LDA #1
        STA FACING
        LDA PX
        CMP #6
        BCC ML_X
        SEC
        SBC #2
        STA K7
        LSR A
        LSR A
        LSR A
        STA WC
        JSR WALL_AT
        BCS ML_X
        LDA K7
        STA PX
ML_X:
        RTS

MOVE_R:
        LDA #0
        STA FACING
        LDA PX
        CMP #152
        BCS MR_X
        CLC
        ADC #2
        STA K7
        CLC
        ADC #7
        LSR A
        LSR A
        LSR A
        STA WC
        JSR WALL_AT
        BCS MR_X
        LDA K7
        STA PX
MR_X:
        RTS

; C = 1 when any solid tile sits at (r0..r1, WC), rows spanning the runner body
WALL_AT:
        LDA PY
        CLC
        ADC #2
        LSR A
        LSR A
        LSR A
        STA WD
        LDA PY
        CLC
        ADC #15
        LSR A
        LSR A
        LSR A
        STA WE
WA_L:
        LDA WD
        STA WA
        LDA WC
        STA WB
        JSR GETTILE
        JSR IS_SOLID
        BCS WA_Y
        LDA WD
        CMP WE
        BEQ WA_N
        INC WD
        JMP WA_L
WA_Y:
        SEC
        RTS
WA_N:
        CLC
        RTS

; C = 1 when a floor tile (solid or platform) is under px or px+7 at row WD
CHECK_FLOOR:
        LDA PX
        LSR A
        LSR A
        LSR A
        STA WC
        LDA WD
        STA WA
        LDA WC
        STA WB
        JSR GETTILE
        JSR IS_FLOOR
        BCS CF_Y
        LDA PX
        CLC
        ADC #7
        LSR A
        LSR A
        LSR A
        STA WC
        LDA WD
        STA WA
        LDA WC
        STA WB
        JSR GETTILE
        JSR IS_FLOOR
        BCS CF_Y
        CLC
        RTS
CF_Y:
        SEC
        RTS

; C = 1 when a solid tile is at the head row WD (px or px+7)
CHECK_HEAD:
        LDA PX
        LSR A
        LSR A
        LSR A
        STA WC
        LDA WD
        STA WA
        LDA WC
        STA WB
        JSR GETTILE
        JSR IS_SOLID
        BCS CH_Y
        LDA PX
        CLC
        ADC #7
        LSR A
        LSR A
        LSR A
        STA WC
        LDA WD
        STA WA
        LDA WC
        STA WB
        JSR GETTILE
        JSR IS_SOLID
        BCS CH_Y
        CLC
        RTS
CH_Y:
        SEC
        RTS

; ===========================================================================
; collision helpers
; ===========================================================================
IS_SOLID:
        CMP #T_GT
        BEQ ISY
        CMP #T_GF
        BEQ ISY
        CMP #T_BLOCK
        BEQ ISY
        CMP #T_GATE
        BEQ ISY
        CLC
        RTS
ISY:
        SEC
        RTS

IS_FLOOR:
        JSR IS_SOLID
        BCS IFY
        CMP #T_PLAT
        BEQ IFY
        CLC
        RTS
IFY:
        SEC
        RTS

; A = tile at map row WA (1..14), col WB (0..19), from the shadow buffer
GETTILE:
        LDA WA
        BEQ GT_Z
        SEC
        SBC #1
        STA T0
        ASL A
        ASL A
        STA K6
        ASL A
        ASL A
        CLC
        ADC K6
        CLC
        ADC WB
        STA PTRL
        LDA #>MAPBUF
        ADC #0
        STA PTRH
        LDY #0
        LDA (PTRL),Y
        RTS
GT_Z:
        LDA #0
        RTS

; ===========================================================================
; shadow map: load the first 20 columns from ROM, render, then scroll
; ===========================================================================
LOAD_LEVEL_INIT:
        LDA #0
        STA ROWC
LLI_R:
        LDA #<LEVEL
        CLC
        ADC ROWC
        STA PTRL
        LDA #>LEVEL
        ADC #0
        STA PTRH
        LDA ROWC
        ASL A
        ASL A
        STA T0
        ASL A
        ASL A
        CLC
        ADC T0
        STA WA
        LDA #>MAPBUF
        ADC #0
        STA WB
        LDX #0
LLI_C:
        LDY #0
        LDA (PTRL),Y
        STA T1
        TXA
        TAY
        LDA T1
        STA (WA),Y
        LDA PTRL
        CLC
        ADC #14
        STA PTRL
        BCC LLI_N
        INC PTRH
LLI_N:
        INX
        CPX #20
        BNE LLI_C
        INC ROWC
        LDA ROWC
        CMP #14
        BNE LLI_R
        ; next column pointer = LEVEL + 280 (256 + 24)
        LDA #<LEVEL
        CLC
        ADC #24
        STA LVLL
        LDA #>LEVEL
        ADC #1
        STA LVLH
        JSR RENDER_MAP
        RTS

; writes the 14 x 20 shadow buffer to the VRAM tilemap (rows 1..14)
RENDER_MAP:
        LDA #1
        STA ROWC
RM_R:
        LDA ROWC
        LDX #0
        JSR SET_VADDR
        LDA ROWC
        SEC
        SBC #1
        ASL A
        ASL A
        STA T0
        ASL A
        ASL A
        CLC
        ADC T0
        STA WA
        LDA #>MAPBUF
        ADC #0
        STA WB
        LDY #0
RM_C:
        LDA (WA),Y
        STA PPUDW
        INY
        CPY #20
        BNE RM_C
        INC ROWC
        LDA ROWC
        CMP #15
        BNE RM_R
        RTS

; scroll the world left one column (8 px)
SCROLL:
        LDA #0
        STA ROWC
SC_R:
        LDA ROWC
        ASL A
        ASL A
        STA T0
        ASL A
        ASL A
        CLC
        ADC T0
        STA WA
        LDA #>MAPBUF
        ADC #0
        STA WB
        LDY #1
SC_C:
        LDA (WA),Y
        DEY
        STA (WA),Y
        INY
        INY
        CPY #20
        BNE SC_C
        INC ROWC
        LDA ROWC
        CMP #14
        BNE SC_R
        ; append the new rightmost column from LVLL/LVLH
        LDA #0
        STA ROWC
SC_N:
        LDY ROWC
        LDA (LVLL),Y
        STA T1
        LDA ROWC
        ASL A
        ASL A
        STA T0
        ASL A
        ASL A
        CLC
        ADC T0
        STA WA
        LDA #>MAPBUF
        ADC #0
        STA WB
        LDY #19
        LDA T1
        STA (WA),Y
        INC ROWC
        LDA ROWC
        CMP #14
        BNE SC_N
        LDA LVLL
        CLC
        ADC #14
        STA LVLL
        BCC SC_ND
        INC LVLH
SC_ND:
        INC CAM
        LDA PX
        SEC
        SBC #8
        STA PX
        ; shift enemies
        LDX #0
SC_E:
        LDA EACT,X
        BEQ SC_EN
        LDA EX,X
        CMP #8
        BCC SC_EK
        SEC
        SBC #8
        STA EX,X
        JMP SC_EN
SC_EK:
        LDA #0
        STA EACT,X
SC_EN:
        INX
        CPX #8
        BNE SC_E
        ; shift player bullets
        LDX #0
SC_B:
        LDA BACT,X
        BEQ SC_BN
        LDA BX,X
        CMP #8
        BCC SC_BK
        SEC
        SBC #8
        STA BX,X
        JMP SC_BN
SC_BK:
        LDA #0
        STA BACT,X
SC_BN:
        INX
        CPX #3
        BNE SC_B
        ; shift enemy bullets
        LDX #0
SC_F:
        LDA FBA,X
        BEQ SC_FN
        LDA FBX,X
        CMP #8
        BCC SC_FK
        SEC
        SBC #8
        STA FBX,X
        JMP SC_FN
SC_FK:
        LDA #0
        STA FBA,X
SC_FN:
        INX
        CPX #4
        BNE SC_F
        JSR RENDER_MAP
        RTS

; ===========================================================================
; firing
; ===========================================================================
FIRE:
        LDX #0
FI_SL:
        LDA BACT,X
        BEQ FI_GOT
        INX
        CPX #3
        BNE FI_SL
        RTS
FI_GOT:
        LDA #1
        STA BACT,X
        LDA #10
        STA COOL
        LDA JOYV
        AND #$04
        BNE FI_UP
        LDA FACING
        BNE FI_LEFT
        LDA PX
        CLC
        ADC #8
        STA BX,X
        LDA PY
        CLC
        ADC #6
        STA BY,X
        LDA #4
        STA BVX,X
        LDA #0
        STA BVY,X
        JMP FI_SND
FI_LEFT:
        LDA PX
        SEC
        SBC #4
        STA BX,X
        LDA PY
        CLC
        ADC #6
        STA BY,X
        LDA #$FC
        STA BVX,X
        LDA #0
        STA BVY,X
        JMP FI_SND
FI_UP:
        LDA PX
        CLC
        ADC #4
        STA BX,X
        LDA PY
        STA BY,X
        LDA #0
        STA BVX,X
        LDA #$FC
        STA BVY,X
FI_SND:
        JSR SFX_SHOOT
        RTS

; ===========================================================================
; player bullets: move, die on walls/edges, hit enemies
; ===========================================================================
PB_UPDATE:
        LDA #0
        STA K0
PB_L:
        LDX K0
        LDA BACT,X
        BNE PB_GO
        JMP PB_N
PB_GO:
        LDA BX,X
        STA K2
        LDA BVX,X
        CLC
        ADC K2
        STA BX,X
        LDA BY,X
        STA K3
        LDA BVY,X
        CLC
        ADC K3
        STA BY,X
        LDA BX,X
        STA K2
        LDA BY,X
        STA K3
        CMP #8
        BCC PB_KILL
        CMP #112
        BCS PB_KILL
        LDA K2
        CMP #154
        BCS PB_KILL
        LDA K2
        CLC
        ADC #1
        LSR A
        LSR A
        LSR A
        STA WB
        LDA K3
        CLC
        ADC #1
        LSR A
        LSR A
        LSR A
        STA WA
        JSR GETTILE
        JSR IS_SOLID
        BCS PB_KILL
        JMP PB_ES
PB_KILL:
        LDX K0
        LDA #0
        STA BACT,X
        JMP PB_N
PB_ES:
        ; enemies
        LDX #0
PB_E:
        LDA EACT,X
        BEQ PB_EN
        CMP #3
        BEQ PB_EN
        ; x overlap: EX < bx+4 and EX+8 > bx
        LDA K2
        CLC
        ADC #4
        STA T0
        LDA EX,X
        CMP T0
        BCS PB_EN
        LDA EX,X
        CLC
        ADC #8
        STA T0
        LDA K2
        CMP T0
        BCS PB_EN
        ; y overlap: EY < by+4 and EY+8 > by
        LDA K3
        CLC
        ADC #4
        STA T0
        LDA EY,X
        CMP T0
        BCS PB_EN
        LDA EY,X
        CLC
        ADC #8
        STA T0
        LDA K3
        CMP T0
        BCS PB_EN
        ; hit
        LDA EACT,X
        STA K1
        LDA #3
        STA EACT,X
        LDA #14
        STA ETM,X
        LDA K1
        CMP #2
        BEQ PB_S20
        LDA #10
        JMP PB_ADD
PB_S20:
        LDA #20
PB_ADD:
        JSR ADDSC
        JSR SFX_HIT
        LDX K0
        LDA #0
        STA BACT,X
        JMP PB_N
PB_EN:
        INX
        CPX #8
        BEQ PB_ED
        JMP PB_E
PB_ED:
        JMP PB_N
PB_N:
        INC K0
        LDA K0
        CMP #3
        BEQ PB_RTS
        JMP PB_L
PB_RTS:
        RTS

; ===========================================================================
; enemies: touch check, soldier walk, explosion timers
; ===========================================================================
EN_UPDATE:
        LDA #0
        STA K0
EN_L:
        LDX K0
        LDA EACT,X
        BNE EN_GO
        JMP EN_NEXT
EN_GO:
        CMP #3
        BNE EN_ND
        JMP EN_DYING
EN_ND:
        ; touch: PX+8 > EX, PX < EX+8, PY+16 > EY, PY < EY+8
        LDA PX
        CLC
        ADC #8
        STA T0
        LDA EX,X
        CMP T0
        BCS EN_NT
        LDA EX,X
        CLC
        ADC #8
        STA T0
        LDA PX
        CMP T0
        BCS EN_NT
        LDA PY
        CLC
        ADC #16
        STA T0
        LDA EY,X
        CMP T0
        BCS EN_NT
        LDA EY,X
        CLC
        ADC #8
        STA T0
        LDA PY
        CMP T0
        BCS EN_NT
        JSR PLAYER_HIT
        LDX K0
EN_NT:
        LDA EACT,X
        CMP #1
        BNE EN_NEXT
        ; soldier: walk left if there is floor under it
        LDA EX,X
        CMP #2
        BCC EN_FREE
        CLC
        ADC #4
        LSR A
        LSR A
        LSR A
        STA WB
        LDA EY,X
        CLC
        ADC #8
        LSR A
        LSR A
        LSR A
        STA WA
        JSR GETTILE
        JSR IS_FLOOR
        BCC EN_NEXT
        ; a solid block stops the walk (no walking through walls)
        LDA EX,X
        SEC
        SBC #1
        STA T0
        LSR A
        LSR A
        LSR A
        STA WB
        LDA EY,X
        LSR A
        LSR A
        LSR A
        STA WA
        JSR GETTILE
        JSR IS_SOLID
        BCS EN_NEXT
        LDX K0
        LDA EX,X
        SEC
        SBC #1
        STA EX,X
        JMP EN_NEXT
EN_FREE:
        LDA #0
        STA EACT,X
        JMP EN_NEXT
EN_DYING:
        LDA ETM,X
        SEC
        SBC #1
        STA ETM,X
        BNE EN_NEXT
        LDA #0
        STA EACT,X
EN_NEXT:
        INC K0
        LDA K0
        CMP #8
        BEQ EN_RTS
        JMP EN_L
EN_RTS:
        RTS

; ===========================================================================
; enemy fire: leftmost on-screen enemy shoots left every 50 frames
; ===========================================================================
ENEMY_FIRE:
        LDX #0
EF_SL:
        LDA FBA,X
        BEQ EF_SF
        INX
        CPX #4
        BNE EF_SL
        RTS
EF_SF:
        STX K1                  ; free bullet slot
        LDA #$FF
        STA K2                  ; best x
        STA K3                  ; best enemy index
        LDX #0
EF_L:
        LDA EACT,X
        CMP #2
        BNE EF_N
        LDA EX,X
        CMP #24
        BCC EF_N
        CMP #149
        BCS EF_N
        CMP K2
        BCS EF_N
        STA K2
        STX K3
EF_N:
        INX
        CPX #8
        BNE EF_L
        LDA K3
        CMP #$FF
        BEQ EF_RTS
        LDX K3
        LDA EY,X
        CLC
        ADC #3
        STA T0                  ; bullet y
        LDA EX,X
        SEC
        SBC #4
        STA T1                  ; bullet x
        LDX K1
        LDA T0
        STA FBY,X
        LDA T1
        STA FBX,X
        LDA #1
        STA FBA,X
        JSR SFX_EFIRE
EF_RTS:
        RTS

; ===========================================================================
; enemy bullets: fly left 2 px a frame
; ===========================================================================
FB_UPDATE:
        LDA #0
        STA K0
FB_L:
        LDX K0
        LDA FBA,X
        BNE FB_GO
        JMP FB_N
FB_GO:
        LDA FBX,X
        CMP #12
        BCS FB_MV
        JMP FB_KILL
FB_MV:
        SEC
        SBC #2
        STA FBX,X
        ; solid tile?
        LDA FBX,X
        CLC
        ADC #1
        LSR A
        LSR A
        LSR A
        STA WB
        LDA FBY,X
        CLC
        ADC #1
        LSR A
        LSR A
        LSR A
        STA WA
        JSR GETTILE
        JSR IS_SOLID
        BCC FB_NS
        JMP FB_KILL
FB_NS:
        ; hit player: FBX+4 > PX, FBX < PX+8, FBY+4 > PY, FBY < PY+16
        LDA FBX,X
        CLC
        ADC #4
        STA T0
        LDA PX
        CMP T0
        BCS FB_N
        LDA FBX,X
        STA T0
        LDA PX
        CLC
        ADC #8
        CMP T0
        BCC FB_N
        LDA FBY,X
        CLC
        ADC #4
        STA T0
        LDA PY
        CMP T0
        BCS FB_N
        LDA FBY,X
        STA T0
        LDA PY
        CLC
        ADC #16
        CMP T0
        BCC FB_N
        JSR PLAYER_HIT
        LDX K0
FB_N:
        INC K0
        LDA K0
        CMP #4
        BEQ FB_RTS
        JMP FB_L
FB_RTS:
        RTS
FB_KILL:
        LDX K0
        LDA #0
        STA FBA,X
        JMP FB_N

; ===========================================================================
; enemy spawning from ENTAB (col, type, row) as their column enters the screen
; ===========================================================================
SPAWN_CHECK:
SP_L:
        LDX SPW
        LDA SPW
        ASL A
        CLC
        ADC SPW
        CLC
        ADC #<ENTAB
        STA K2
        LDA #>ENTAB
        ADC #0
        STA K3
        LDY #0
        LDA (K2),Y
        CMP #$FF
        BEQ SP_DONE
        STA K4
        LDA CAM
        CLC
        ADC #19
        CMP K4
        BCC SP_DONE
        ; find a free enemy slot
        LDX #0
SP_FS:
        LDA EACT,X
        BEQ SP_FREE
        INX
        CPX #8
        BNE SP_FS
        RTS
SP_FREE:
        LDA K4
        SEC
        SBC CAM
        ASL A
        ASL A
        ASL A
        STA K5
        LDY #1
        LDA (K2),Y
        STA EACT,X
        LDY #2
        LDA (K2),Y
        ASL A
        ASL A
        ASL A
        SEC
        SBC #8
        STA EY,X
        LDA K5
        STA EX,X
        LDA #0
        STA ETM,X
        INC SPW
        JMP SP_L
SP_DONE:
        RTS

; ===========================================================================
; player hit / death / respawn
; ===========================================================================
PLAYER_HIT:
        LDA PAUSE
        BNE PH_RTS
        LDA HITMR
        BNE PH_RTS
PLAYER_FALL:
        DEC LIVES
        LDA LIVES
        BEQ PH_OVER
        LDA #45
        STA PAUSE
        LDA #0
        STA VY
        STA ONG
        STA HITMR
        JSR SFX_DIE
PH_RTS:
        RTS
PH_OVER:
        JMP GAME_OVER

GAME_OVER:
        LDA #0
        STA STMR
        STA PAUSE
        JSR HIDE_ACT
        JSR SHOW_OVER
        JSR SFX_OVER
        LDA #2
        STA ST
        JMP MAINLOOP

MISSION_DONE:
        LDA #50
        JSR ADDSC
        JSR SFX_WIN
        LDA #0
        STA STMR
        STA PAUSE
        JSR HIDE_ACT
        JSR SHOW_COMPLETE
        LDA #3
        STA ST
        JMP MAINLOOP

; put the runner back on the ground (row 13) if possible, else the first
; solid surface in screen columns 1..9, rows 1..12
RESPAWN:
        LDA #1
        STA K0
RS_G:
        LDA #13
        STA WA
        LDA K0
        STA WB
        JSR GETTILE
        BEQ RS_GN
        CMP #6
        BCS RS_GN
        JMP RS_FOUND
RS_GN:
        INC K0
        LDA K0
        CMP #10
        BNE RS_G
        ; pass 2: elevated surfaces
        LDA #1
        STA K0
RS_C:
        LDA #1
        STA K1
RS_R:
        LDA K1
        STA WA
        LDA K0
        STA WB
        JSR GETTILE
        BEQ RS_N
        CMP #T_TREE
        BEQ RS_N
        CMP #6
        BCS RS_N
        JMP RS_FOUND
RS_N:
        INC K1
        LDA K1
        CMP #13
        BNE RS_R
        INC K0
        LDA K0
        CMP #10
        BNE RS_C
        ; nothing found: back to the start pad
        LDA #16
        STA PX
        LDA #START_Y
        STA PY
        LDA #0
        STA VY
        LDA #1
        STA ONG
        RTS
RS_FOUND:
        LDA K0
        ASL A
        ASL A
        ASL A
        STA PX
        LDA K1
        ASL A
        ASL A
        ASL A
        SEC
        SBC #16
        STA PY
        LDA #0
        STA VY
        STA COOL
        STA FACING
        LDA #1
        STA ONG
        LDA #3
        STA GCNT
        LDA #60
        STA HITMR
        RTS

; ===========================================================================
; sprites: 0/1 runner, 2..4 player bullets, 5..12 enemies, 13..16 enemy bullets
; ===========================================================================
PUT_SPR:
        LDA WA
        STA OAMDT
        LDA WB
        STA OAMDT
        LDA WC
        STA OAMDT
        LDA WF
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
        LDX #17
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
        ; sprite 0: head
        LDA PX
        STA WA
        LDA PY
        STA WB
        LDA #0
        STA WC
        STA WF
        LDA PAUSE
        BNE US_0
        LDA #T_PHEAD
        STA WC
        LDA FACING
        BEQ US_0
        LDA #$80
        STA WF
US_0:
        JSR PUT_SPR
        ; sprite 1: body
        LDA PX
        STA WA
        LDA PY
        CLC
        ADC #8
        STA WB
        LDA #0
        STA WC
        STA WF
        LDA PAUSE
        BNE US_1
        LDA ONG
        BEQ US_1J
        LDA #T_PBODY1
        STA WC
        LDA JOYV
        AND #$03
        BEQ US_1F
        LDA ANIM
        AND #4
        BEQ US_1F
        LDA #T_PBODY2
        STA WC
        JMP US_1F
US_1J:
        LDA #T_PJUMP
        STA WC
US_1F:
        LDA FACING
        BEQ US_1
        LDA #$80
        STA WF
US_1:
        JSR PUT_SPR
        ; sprites 2..4: player bullets
        LDX #0
US_PB:
        LDA BX,X
        STA WA
        LDA BY,X
        STA WB
        LDA #0
        STA WC
        STA WF
        LDA BACT,X
        BEQ US_PB2
        LDA #T_PBULLET
        STA WC
US_PB2:
        JSR PUT_SPR
        INX
        CPX #3
        BNE US_PB
        ; sprites 5..12: enemies
        LDX #0
US_EN:
        LDA EX,X
        STA WA
        LDA EY,X
        STA WB
        LDA #0
        STA WC
        STA WF
        LDA EACT,X
        CMP #1
        BNE US_E2
        LDA #T_SOL1
        STA WC
        LDA ANIM
        AND #8
        BEQ US_E0
        LDA #T_SOL2
        STA WC
        JMP US_E0
US_E2:
        CMP #2
        BNE US_E3
        LDA #T_GUN
        STA WC
        JMP US_E0
US_E3:
        CMP #3
        BNE US_E0
        LDA #T_EX1
        STA WC
        LDA ANIM
        AND #2
        BEQ US_E0
        LDA #T_EX2
        STA WC
US_E0:
        LDA EACT,X
        BNE US_EP
        LDA #$FF
        STA WB
US_EP:
        JSR PUT_SPR
        INX
        CPX #8
        BNE US_EN
        ; sprites 13..16: enemy bullets
        LDX #0
US_FB:
        LDA FBX,X
        STA WA
        LDA FBY,X
        STA WB
        LDA #0
        STA WC
        STA WF
        LDA FBA,X
        BEQ US_FB2
        LDA #T_EBULLET
        STA WC
US_FB2:
        JSR PUT_SPR
        INX
        CPX #4
        BNE US_FB
        RTS

; ===========================================================================
; screens
; ===========================================================================
SHOW_TITLE:
        JSR CLEAR_MAP
        JSR HIDE_ACT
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
        ; "COMMANDO" row 4 col 6
        LDA #6
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_NAME
        STA TXTPL
        LDA #>S_NAME
        STA TXTPH
        JSR DRAW_TEXT
        ; diorama: ground strip rows 8/9 cols 2..17
        LDA #8
        LDX #2
        JSR SET_VADDR
        LDA #T_GT
        LDX #16
ST_G1:
        STA PPUDW
        DEX
        BNE ST_G1
        LDA #9
        LDX #2
        JSR SET_VADDR
        LDA #T_GF
        LDX #16
ST_G2:
        STA PPUDW
        DEX
        BNE ST_G2
        ; trees on the strip
        LDA #7
        LDX #4
        JSR SET_VADDR
        LDA #T_TREE
        STA PPUDW
        LDA #7
        LDX #13
        JSR SET_VADDR
        LDA #T_TREE
        STA PPUDW
        ; blocks at cols 9/10 rows 6/7
        LDA #6
        LDX #9
        JSR SET_VADDR
        LDA #T_BLOCK
        STA PPUDW
        STA PPUDW
        LDA #7
        LDX #9
        JSR SET_VADDR
        LDA #T_BLOCK
        STA PPUDW
        STA PPUDW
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
        LDA #5
        STA TXTC
        LDA #3
        STA TXTR
        LDA #<S_OVER
        STA TXTPL
        LDA #>S_OVER
        STA TXTPH
        JSR DRAW_TEXT
        LDA #6
        STA TXTC
        LDA #6
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        LDA #6
        LDX #12
        JSR SET_VADDR
        JSR PRINT_SCORE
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

SHOW_COMPLETE:
        JSR CLEAR_MAP
        JSR HIDE_ACT
        ; "mission complete" row 4 col 2 (16 chars)
        LDA #2
        STA TXTC
        LDA #4
        STA TXTR
        LDA #<S_MISSION
        STA TXTPL
        LDA #>S_MISSION
        STA TXTPH
        JSR DRAW_TEXT
        LDA #6
        STA TXTC
        LDA #7
        STA TXTR
        LDA #<S_SCORE
        STA TXTPL
        LDA #>S_SCORE
        STA TXTPH
        JSR DRAW_TEXT
        LDA #7
        LDX #12
        JSR SET_VADDR
        JSR PRINT_SCORE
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

; four score digits through PPUDW (VRAM address already set)
PRINT_SCORE:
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

; ===========================================================================
; start a game
; ===========================================================================
START_GAME:
        LDA #0
        STA SC0
        STA SC1
        STA SC2
        STA SC3
        STA CAM
        STA SPW
        STA PAUSE
        STA HITMR
        STA SCDL
        STA COOL
        STA VY
        STA FACING
        STA ONG
        LDA #3
        STA LIVES
        LDA #60
        STA EFIRT
        JSR CLEAR_SPR_DATA
        JSR LOAD_LEVEL_INIT
        JSR DRAW_HUD_LABELS
        JSR DRAW_HUD
        LDA #START_X
        STA PX
        LDA #START_Y
        STA PY
        LDA #1
        STA ONG
        LDA #3
        STA GCNT
        JSR SPAWN_CHECK
        JSR UPDATE_SPRITES
        LDA #1
        STA ST
        RTS

CLEAR_SPR_DATA:
        LDX #0
CSD_L:
        LDA #0
        STA EACT,X
        STA EX,X
        STA EY,X
        STA ETM,X
        INX
        CPX #8
        BNE CSD_L
        LDX #0
CSD_B:
        LDA #0
        STA BACT,X
        STA BX,X
        STA BY,X
        STA BVX,X
        STA BVY,X
        INX
        CPX #3
        BNE CSD_B
        LDX #0
CSD_F:
        LDA #0
        STA FBA,X
        STA FBX,X
        STA FBY,X
        INX
        CPX #4
        BNE CSD_F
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
        LDA #0
        STA SFXD
        LDA #24
        LDX #8
        JMP SFX_PLAY
SFX_JUMP:
        LDA #1
        STA SFXD
        LDA #44
        LDX #10
        JMP SFX_PLAY
SFX_HIT:
        LDA #0
        STA SFXD
        LDA #70
        LDX #10
        JMP SFX_PLAY
SFX_EFIRE:
        LDA #0
        STA SFXD
        LDA #56
        LDX #6
        JMP SFX_PLAY
SFX_DIE:
        LDA #1
        STA SFXD
        LDA #16
        LDX #44
        JMP SFX_PLAY
SFX_WIN:
        LDA #0
        STA SFXD
        LDA #90
        LDX #60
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

DRAW_HUD_LABELS:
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
        RTS

; A = tens of points to add (0..99, BCD digits with carry, capped at 9990)
ADDSC:
        STA T0
AS_L:
        LDA T0
        BEQ AS_DONE
        INC SC1
        LDA SC1
        CMP #10
        BCC AS_DEC
        LDA #0
        STA SC1
        INC SC2
        LDA SC2
        CMP #10
        BCC AS_DEC
        LDA #0
        STA SC2
        INC SC3
        LDA SC3
        CMP #10
        BCC AS_DEC
        LDA #9
        STA SC3
        STA SC2
        STA SC1
        JMP AS_DONE
AS_DEC:
        DEC T0
        JMP AS_L
AS_DONE:
        LDA #1
        STA SCDL
        RTS

; ===========================================================================
; DATA
; ===========================================================================
        .org $6000
TILES:
;@@TILES@@

        .org $6600
S_BLOOD:
        .asciiz 'blood-8'
S_NAME:
        .asciiz 'COMMANDO'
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
S_MISSION:
        .asciiz 'mission complete'

        .org $6700
; lead - pulse periods (24000 / (p + 1)), eighth notes = 12 frames
LEAD_N:
        .byte 80, 53, 40, 53, 33, 35, 40, 45
        .byte 80, 53, 40, 53, 35, 40, 45, 53
        .byte 60, 40, 27, 40, 33, 35, 40, 45
        .byte 80, 53, 40, 33, 35, 45, 40, 0
        .byte $FF
LEAD_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; bass - triangle periods (16000 / (p + 1)), eighth notes = 12 frames
BASS_N:
        .byte 217, 217, 108, 217, 217, 217, 108, 217
        .byte 144, 144, 71, 144, 144, 144, 71, 144
        .byte 162, 162, 80, 162, 162, 162, 80, 162
        .byte 217, 217, 108, 217, 217, 217, 108, 193
        .byte $FF
BASS_D:
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12
        .byte 12, 12, 12, 12, 12, 12, 12, 12

; drums - noise period + 1 (7 = hat, 41 = snare), 0 = rest, 4-bar march loop
DRUM_N:
        .byte 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 7
        .byte 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 0, 41, 7, 41, 7
        .byte 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 7
        .byte 41, 0, 7, 0, 41, 0, 7, 0, 41, 0, 7, 0, 41, 41, 41, 41
        .byte $FF
DRUM_D:
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
        .byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6

        .org $6900
; stage: 250 columns x 14 rows (rows 1..14), column-major
LEVEL:
;@@LEVEL@@

; enemy spawn table: (world column, type, row) triples, $FF ends
ENTAB:
;@@ENTAB@@
