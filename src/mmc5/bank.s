.include "mmc5.inc"
.export bank__init

.segment "ZEROPAGE"
bank__prg:  .res 1
bank__data: .res 1

.segment "BSS"
mmc5__chr:    .res 1
mmc5__mirror: .res 1

.segment "STARTUP_MAP"
bank__init:
    lda #$80
    sta MMC5_PRG_8000
    lda #$81
    sta MMC5_PRG_A000
    inc bank__data
    lda #0
    sta MMC5_WRAM_BANK
    sta MMC5_CHR_MODE
    sta MMC5_CHR_UPPER
    sta MMC5_CHR_SPRITE + 7
    sta MMC5_CHR_BACKGROUND + 3
    sta MMC5_SPLIT_CONTROL
    lda #2
    sta MMC5_EXRAM_MODE
    lda #<HEADER_MIRROR
    sta mmc5__mirror
    lda #<($44 + ($0C * HEADER_MIRROR))
    sta MMC5_NAMETABLES
