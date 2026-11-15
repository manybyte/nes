.include "m30.inc"
.export _bank_prg_get

.segment "CODE"
_bank_prg_get:
    lda bank__reg
    and #PRG_FIELD
    ldx #0
    rts
