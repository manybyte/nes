NES_LIBRARY = 1
.include "nes/bank.inc"
.export bank__stack, bank__depth

.segment "BSS"
bank__stack:
    .res BANK_STACK_DEPTH
bank__depth:
    .res 1
