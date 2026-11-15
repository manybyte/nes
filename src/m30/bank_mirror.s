.include "m30.inc"
.import NES_MIRRORING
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
    pha
    lda bank__reg             ; one read: a hook that moves the screen cannot mix into the field
    and #<~SCREEN_FIELD
    tsx
    ora $0101,x               ; screen from the mode, PRG and CHR kept
    tax
    pla
    txa
    sta bank__reg
:
    tax
    sta bank__conflict,x
    lda bank__reg
    cpx bank__reg             ; an NMI between the two stores moved the split: write the shadow again
    bne :-
done:
    rts
