.importzp bank__reg
.export _bank_prg_get

.segment "CODE"
_bank_prg_get:
    lda bank__reg
    ldx #0
    rts
