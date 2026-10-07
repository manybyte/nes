NES_LIBRARY = 1
.include "nes/sys.inc"
.include "nes/ppu.inc"
.export sys__measure, sys__region

MISSED_VBLANK_HI = 16
PAL_MIN          = 2424
DENDY_MIN        = 2643

.segment "BSS"
sys__region:
    .res 1

.segment "STARTUP_LIB"
sys__measure:
    ldx #0
    ldy #0
    bit PPU_STATUS
sync_1:
    bit PPU_STATUS
    bpl sync_1
sync_2:
    bit PPU_STATUS
    bpl sync_2
count:
    inx
    beq carry
tick:
    bit PPU_STATUS
    bmi measured
    jmp count
carry:
    iny
    jmp tick
measured:
    cpy #MISSED_VBLANK_HI
    bcc classify
    tya
    lsr a
    tay
    txa
    ror a
    tax
classify:
    cpx #<DENDY_MIN
    tya
    sbc #>DENDY_MIN
    lda #SYS_DENDY
    bcs store
    cpx #<PAL_MIN
    tya
    sbc #>PAL_MIN
    lda #SYS_PAL
    bcs store
    lda #SYS_NTSC
store:
    sta sys__region

.segment "CODE"
.proc _sys_region
    lda sys__region
    ldx #0
    rts
.endproc
