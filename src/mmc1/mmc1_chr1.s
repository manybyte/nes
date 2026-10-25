.importzp mmc1__chr1
.import mmc1__put_chr1
.export _mmc1_chr1

.segment "CODE"
_mmc1_chr1:
    sta mmc1__chr1
    jmp mmc1__put_chr1
