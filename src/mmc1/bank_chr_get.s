.importzp mmc1__chr0
.export _bank_chr_get

.segment "CODE"
_bank_chr_get:
    lda mmc1__chr0
    lsr a
    ldx #0
    rts
