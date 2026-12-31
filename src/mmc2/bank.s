.include "mmc2.inc"
.export bank__init

.segment "ZEROPAGE"
bank__prg: .res 1
.exportzp _bank_shadow := bank__prg

.segment "BSS"
mmc2__chr:    .res 1
mmc2__mirror: .res 1

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta MMC2_PRG_BANK
    sta MMC2_CHR_LOW_FD
    sta MMC2_CHR_LOW_FE
    lda #1
    sta MMC2_CHR_HIGH_FD
    sta MMC2_CHR_HIGH_FE
    lda #<HEADER_MIRROR
    sta mmc2__mirror
    sta MMC2_MIRROR
