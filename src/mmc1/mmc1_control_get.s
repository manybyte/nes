.importzp mmc1__ctrl
.export _mmc1_control_get

.segment "CODE"
_mmc1_control_get:
    lda mmc1__ctrl
    ldx #0
    rts
