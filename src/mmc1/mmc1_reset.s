.importzp mmc1__ctrl
.import mmc1__put_ctrl
.export _mmc1_reset

.include "control.inc"

.segment "CODE"
_mmc1_reset:
    lda #<MMC1_DEFAULT
    sta mmc1__ctrl
    jmp mmc1__put_ctrl
