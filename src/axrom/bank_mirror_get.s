NES_LIBRARY = 1
.include "nes/bank.inc"
.importzp bank__reg
.export _bank_mirror_get

.segment "CODE"
_bank_mirror_get:
    lda bank__reg
    lsr a
    lsr a
    lsr a
    lsr a
    and #1
    ora #BANK_MIRROR_LOW
    ldx #0
    rts
