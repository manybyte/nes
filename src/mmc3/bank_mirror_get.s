.include "mmc3.inc"

.segment "CODE"
_bank_mirror_get:
    lda mmc3__mirror
    ldx #0
    rts
