.include "mmc5.inc"

.segment "CODE"
_bank_data_get:
    lda bank__data
    ldx #0
    rts
