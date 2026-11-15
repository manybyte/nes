.include "m30.inc"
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
    eor bank__reg
    and #PRG_FIELD
    eor bank__reg             ; PRG from A, CHR and screen kept
    sta bank__reg
:
    tax
    sta bank__conflict,x
    lda bank__reg
    cpx bank__reg             ; an NMI between the two stores moved the split: write the shadow again
    bne :-
    rts
