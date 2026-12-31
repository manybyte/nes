.repeat 16, bank
    .segment .sprintf("CHR%d", bank)
    .byte $40 + bank
    .res $1FFE, 0
    .byte $A0 + bank
.endrepeat

.segment "PRG0"
.export _prg0
_prg0: .byte $80
.segment "PRG1"
.export _prg1
_prg1: .byte $81
.segment "PRG2"
.export _prg2
_prg2: .byte $82
.segment "PRG3"
.export _prg3
_prg3: .byte $83
