.include "a53.inc"
.export _bank_prg_get

.segment "CODE"
_bank_prg_get:
    lda bank__prg
    and #$0F
    ldx #0
    rts
