.include "mmc4.inc"

.segment "CODE"
_bank_chr_get:
    lda mmc4__chr
    ldx #0
    rts
