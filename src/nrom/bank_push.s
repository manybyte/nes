.import bank__none
.export _bank_push := bank__none
.export _bank_can_push

.segment "CODE"
_bank_can_push:
    cmp #1
    lda #0
    ldx #0
    bcs :+
    lda #1                      ; bank 0 is always mapped
:
    rts
