.importzp mmc1__ctrl
.export _bank_mirror_get

.segment "CODE"
_bank_mirror_get:
    lda mmc1__ctrl
    and #3
    eor #2
    ldx #0
    rts
