.include "mmc2.inc"

.segment "CODE"
_bank_chr_get:
    lda mmc2__chr
    ldx #0
    rts
