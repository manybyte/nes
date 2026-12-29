.import cnrom__chr
.export _bank_chr_get

.segment "CODE"
_bank_chr_get:
    lda cnrom__chr
    ldx #0
    rts
