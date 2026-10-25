.importzp ptr4, tmp4
.import _bank_far, popa
.export _bank_call

.segment "CODE"
_bank_call:
    sta ptr4
    stx ptr4+1
    jsr popa
    sta tmp4
    jmp _bank_far
