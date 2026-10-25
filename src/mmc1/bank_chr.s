.importzp mmc1__chr0, mmc1__chr1
.import mmc1__put_chr0, mmc1__put_chr1
.export _bank_chr

.segment "CODE"
_bank_chr:
    asl a
    sta mmc1__chr0
    ora #1
    sta mmc1__chr1
    jsr mmc1__put_chr0
    jmp mmc1__put_chr1
