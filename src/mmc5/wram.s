.include "mmc5.inc"
.import NES_WRAM_SHIFT
COUNT = (NES_WRAM_SHIFT = 7) + 2 * (NES_WRAM_SHIFT = 8) + 4 * (NES_WRAM_SHIFT = 9) + 8 * (NES_WRAM_SHIFT = 10) + 16 * (NES_WRAM_SHIFT = 11)
.include "../wram.inc"
.export _mmc5_wram_enable := _wram_enable
.export _mmc5_wram_disable := _wram_disable

_wram_enable:
    cmp #<COUNT
    bcs invalid
    ldx #<COUNT
    cpx #2
    bne :+
    asl a
    asl a                       ; ETROM's second 8 KiB chip is selected by bit 2
:
    sta MMC5_WRAM_BANK
    lda #2
    sta MMC5_RAM_PROTECT1
    lda #1
    sta MMC5_RAM_PROTECT2
    bne accepted

_wram_disable:
    lda #<COUNT
    beq invalid
    lda #0
    sta MMC5_RAM_PROTECT1
    sta MMC5_RAM_PROTECT2
accepted:
    lda #1
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
