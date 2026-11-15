.include "a53.inc"
.export _bank_mirror_get

.segment "CODE"
_bank_mirror_get:
    lda a53__mirror
    eor #2                      ; mode bits -> BANK_MIRROR_*
    ldx #0
    rts
