.include "mmc5.inc"

.segment "CODE"
_bank_chr_get:
    lda mmc5__chr
    ldx #0
    rts
