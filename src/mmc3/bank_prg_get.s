.include "mmc3.inc"

.segment "CODE"
_bank_prg_get:
    lda bank__prg
    ldx #0
    rts
