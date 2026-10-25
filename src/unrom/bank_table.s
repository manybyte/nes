.export bank__conflict

.segment "BANK_TABLE"
bank__conflict:
    .repeat 8, bank
    .byte bank
    .endrepeat

.segment "BANK_TABLE_HI"
    .repeat 8, bank
    .byte 8 + bank
    .endrepeat
