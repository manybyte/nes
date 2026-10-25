.importzp mmc1__ctrl
.import mmc1__put_ctrl
.export _mmc1_control

.segment "CODE"
_mmc1_control:
    sta mmc1__ctrl
    jmp mmc1__put_ctrl
