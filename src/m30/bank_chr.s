.include "m30.inc"
.import NES_MIRRORING
.importzp m30__chr
.import m30__apply_current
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
    sta m30__chr
    jmp m30__apply_current
done:
    rts
