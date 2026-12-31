.include "mmc5.inc"

.segment "CODE"
_bank_mirror_get:
    lda mmc5__mirror
    ldx #0
    rts
