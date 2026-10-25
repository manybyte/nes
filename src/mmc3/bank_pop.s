.include "mmc3.inc"
.import bank__stack, bank__depth

.segment "CODE"
_bank_pop:
    ldx bank__depth
    lda bank__stack-1,x
    dex
    stx bank__depth
    jmp _bank_data
