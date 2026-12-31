NES_LIBRARY = 1
.import NES_WRAM_SHIFT, NES_CHR_BANKS
.import _mmc1_wram_bank, mmc1__wram_mode
; Larger RAMs use CHR address lines only available on CHR RAM boards.
COUNT = (NES_WRAM_SHIFT = 7) + (NES_CHR_BANKS = 0) * (2 * (NES_WRAM_SHIFT = 8) + 4 * (NES_WRAM_SHIFT = 9))
.include "../wram.inc"

_wram_enable:
    cmp #<COUNT
    bcs invalid
    ldx #<COUNT
    cpx #1
    beq :+
    jsr _mmc1_wram_bank
:
    lda #1
    bne mode
_wram_disable:
    lda #<COUNT
    beq invalid
    lda #0
mode:
    jsr mmc1__wram_mode
    lda #1
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
