.include "mmc4.inc"

.segment "CODE"
_bank_mirror_get:
    lda mmc4__mirror
    ldx #0
    rts
