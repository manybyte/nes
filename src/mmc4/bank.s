.include "mmc4.inc"
.export bank__init

.segment "ZEROPAGE"
bank__prg: .res 1
.exportzp _bank_shadow := bank__prg

.segment "BSS"
mmc4__chr:    .res 1
mmc4__mirror: .res 1

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta MMC4_PRG_BANK
    sta MMC4_CHR_LOW_FD
    sta MMC4_CHR_LOW_FE
    lda #1
    sta MMC4_CHR_HIGH_FD
    sta MMC4_CHR_HIGH_FE
    lda #<HEADER_MIRROR
    sta mmc4__mirror
    sta MMC4_MIRROR
