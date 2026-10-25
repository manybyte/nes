.include "mmc3.inc"

.segment "CODE"
_bank_chr_get:
    lda mmc3__chr
    lsr a
    lsr a
    lsr a
    ldx #0
    rts
