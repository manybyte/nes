.include "mmc3.inc"

.segment "CODE"
_mmc3_chr_get:
    tax
    lda mmc3__chr,x
    ldx #0
    rts
