.include "m30.inc"
.import NES_MIRRORING
.importzp m30__screen
.import m30__apply_current
.forceimport bank__restore
.export _bank_mirror

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_LOW
    bcc done                  ; V/H lacks: solder pads
    cmp #BANK_MIRROR_FOUR
    bcs done
    ldx #<(NES_MIRRORING = 2) ; LOW/HIGH on one-screen boards only
    beq done
    and #1
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    sta m30__screen
    jmp m30__apply_current
done:
    rts
