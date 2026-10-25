.importzp ptr4
.export _bank_far, bank__farjmp

.segment "CODE"
_bank_far:
bank__farjmp:
    jmp (ptr4)
