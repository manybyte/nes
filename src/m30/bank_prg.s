.include "m30.inc"
.import bank__misuse, m30__apply
.forceimport bank__restore
.export _bank_prg

.segment "CODE"
_bank_prg:
    tsx
    pha
    lda $0102,x
    asl a
    bcc ok
    bmi ok
    jmp bank__misuse
ok:
    pla
    jmp m30__apply
