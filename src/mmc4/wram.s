NES_LIBRARY = 1
.import NES_WRAM_SHIFT
COUNT = (NES_WRAM_SHIFT = 7)
.include "../wram.inc"

; MMC4 RAM has no bank or write-protection register. Enabling bank 0
; and finishing an access are successful no-ops on a populated board.
.segment "CODE"
_wram_enable:
    cmp #<COUNT
    bcs invalid
_wram_disable:
    lda #<COUNT
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
