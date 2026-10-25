.include "mmc3.inc"
.import bank__stack, bank__depth

.segment "CODE"
_bank_push:
    ldx bank__depth
    pha
    lda bank__data
    sta bank__stack,x
    inx
    stx bank__depth
    pla
    jmp _bank_data
