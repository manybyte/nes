.include "a53.inc"
.export _bank_chr_get

.segment "CODE"
_bank_chr_get:
    lda a53__chr
    and #3
    ldx #0
    rts
