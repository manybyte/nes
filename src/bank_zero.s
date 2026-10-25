.export bank__zero, bank__none

.segment "CODE"
bank__zero:
    lda #0
    ldx #0
bank__none:
    rts
