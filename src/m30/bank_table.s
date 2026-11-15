.export bank__conflict

.segment "RODATA"
bank__conflict:
    .repeat 256, value
    .byte value
    .endrepeat
