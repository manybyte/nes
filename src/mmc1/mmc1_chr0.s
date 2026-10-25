.importzp mmc1__chr0
.import mmc1__put_chr0
.export _mmc1_chr0

.segment "CODE"
_mmc1_chr0:
    sta mmc1__chr0
    jmp mmc1__put_chr0
