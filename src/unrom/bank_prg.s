.import NES_PRG_BANKS
.importzp bank__reg
.import bank__conflict, bank__misuse
.forceimport bank__restore
.export _bank_prg

.segment "CODE"
_bank_prg:
    cmp #<NES_PRG_BANKS
    bcc :+
    rts
:
    tsx
    pha
    lda $0102,x
    asl a
    bcc ok
    bmi ok
    jmp bank__misuse
ok:
    pla
    sta bank__reg
    tax
    sta bank__conflict,x
    rts
