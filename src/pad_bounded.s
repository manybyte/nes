NES_LIBRARY = 1
.include "nes/pad.inc"
.importzp tmp1, tmp3
.import popa, pad__read, pad__commit

.segment "CODE"
.proc _pad_poll_bounded
    sta tmp3
    jsr popa
    cmp #2
    bcs failed
    tax
    lda tmp3
    cmp #2
    bcc failed
    jsr pad__read
again:
    sta tmp1
    jsr pad__read
    cmp tmp1
    beq stable
    dec tmp3
    ldy tmp3
    cpy #1
    bne again
failed:
    lda #0
    tax
    rts
stable:
    jsr pad__commit
    lda #1
    rts
.endproc
