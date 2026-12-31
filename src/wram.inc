.include "nes/wram.inc"
.import board__battery

; COUNT is a link-time constant supplied by each backend.
.segment "CODE"
_wram_kind:
    lda #<((COUNT <> 0) * (WRAM_VOLATILE + board__battery))
    ldx #0
    rts
_wram_banks:
    lda #<COUNT
    ldx #0
    rts
