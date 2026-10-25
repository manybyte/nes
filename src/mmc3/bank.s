.include "mmc3.inc"
.export bank__init

.segment "ZEROPAGE"
bank__reg:
    .res 1
bank__prg:
    .res 1
bank__data:
    .res 1

.segment "BSS"
mmc3__chr:
    .res 6
mmc3__invert:
    .res 1
mmc3__mirror:
    .res 1

.segment "RODATA"
mmc3__layout:
    .byte 0, 2, 4, 5, 6, 7, 0, 1

.segment "CODE"
mmc3__put:
    pha
    txa
    ora mmc3__invert
    sta bank__reg
    sta REG_SELECT
    pla
    sta REG_DATA
    rts

.segment "STARTUP_MAP"
bank__init:
    ldx #DATA_REGISTER
init:
    lda mmc3__layout,x
    cpx #PRG_REGISTER
    bcs prg
    sta mmc3__chr,x
prg:
    jsr mmc3__put
    dex
    bpl init
    inc bank__data
    lda #<HEADER_MIRROR
    sta mmc3__mirror
    sta REG_MIRROR
    lda #MMC3_WRAM_OFF
    sta REG_WRAM
