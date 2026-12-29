NES_LIBRARY = 1
.include "nes/bank.inc"
.import bank__stack, bank__depth

.segment "CODE"
_bank_pop:
    ldx bank__depth
    beq empty
    dex
    lda bank__stack,x
    stx bank__depth
    jmp _bank_data
empty:
    rts
