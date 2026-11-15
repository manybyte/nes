.include "m30.inc"
.export _bank_chr_get

.segment "CODE"
_bank_chr_get:
    lda bank__reg
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    and #3
    ldx #0
    rts
