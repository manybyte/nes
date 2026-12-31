.include "mmc2.inc"

.segment "CODE"
_bank_mirror_get:
    lda mmc2__mirror
    ldx #0
    rts
