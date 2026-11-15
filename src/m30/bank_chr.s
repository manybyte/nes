.include "m30.inc"
.import NES_MIRRORING
.forceimport bank__restore
.export _bank_chr

.segment "CODE"
_bank_chr:
    and #3
    ldx #<(NES_MIRRORING = 3)
    beq ok
    cmp #3
    beq done                ; four-screen: bank 3 holds the nametables; the field stays
ok:
    asl a
    asl a
    asl a
    asl a
    asl a
    pha
    lda bank__reg           ; one read: an NMI that moves the split cannot mix into the field
    and #<~CHR_FIELD
    tsx
    ora $0101,x             ; CHR from A, PRG and screen kept
    tax
    pla
    txa
    sta bank__reg
:
    tax
    sta bank__conflict,x
    lda bank__reg
    cpx bank__reg           ; an NMI between the two stores moved the split: write the shadow again
    bne :-
done:
    rts
