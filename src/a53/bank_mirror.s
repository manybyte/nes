.include "a53.inc"
.forceimport bank__restore
.export _bank_mirror

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_FOUR      ; no four-screen on this board
    bcs done
    eor #2                      ; BANK_MIRROR_* -> mode bits
    sta a53__mirror
retry:
    lda a53__mirror
    ora #MODE_BASE
    ldx #REG_MODE
    jsr a53__put
    eor a53__mirror             ; an NMI between the shadow store and the data
    and #3                      ; write left the hardware on its mode: resend
    bne retry
done:
    rts
