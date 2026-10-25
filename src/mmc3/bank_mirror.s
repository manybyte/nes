.include "mmc3.inc"

.segment "CODE"
_bank_mirror:
    cmp #<((HEADER_MIRROR <> BANK_MIRROR_FOUR) * BANK_MIRROR_LOW)
    bcs ignored
    sta mmc3__mirror
    sta REG_MIRROR
ignored:
    rts
