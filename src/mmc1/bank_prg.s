.import bank__misuse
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
    jmp bank__restore
