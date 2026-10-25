.include "nes/bank.inc"
.import bank__stack, bank__depth, _bank_prg
.export _bank_pop

.segment "CODE"
_bank_pop:
    ldx bank__depth
    lda bank__stack-1,x
    dex
    stx bank__depth
    jmp _bank_prg
