.include "nes/bank.inc"
.importzp bank__reg
.import bank__stack, bank__depth, _bank_prg
.export _bank_push

.segment "CODE"
_bank_push:
    ldx bank__depth
    pha
    lda bank__reg
    sta bank__stack,x
    inx
    stx bank__depth
    pla
    jmp _bank_prg
