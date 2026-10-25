.importzp mmc1__ctrl
.import mmc1__put_ctrl
.export _bank_mirror

.segment "CODE"
_bank_mirror:
    eor #2
    eor mmc1__ctrl
    and #3
    eor mmc1__ctrl
    sta mmc1__ctrl
    jmp mmc1__put_ctrl
