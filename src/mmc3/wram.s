.include "mmc3.inc"
.import NES_WRAM_SHIFT
COUNT = (NES_WRAM_SHIFT = 7)
.include "../wram.inc"

_wram_enable:
    cmp #<COUNT
    bcs invalid
    lda #MMC3_WRAM_ON
    bne store
_wram_disable:
    lda #<COUNT
    beq invalid
    lda #MMC3_WRAM_OFF
store:
    sta REG_WRAM
    lda #1
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
