; Distinct signatures at both ends of each 8 KiB pattern bank.
.segment "CHARS"
.repeat 4, bank
    .byte $40 + bank
    .res $1FFE, 0
    .byte $A0 + bank
.endrepeat

.export _fixed_marker
.segment "PRG0"
_fixed_marker:
    .byte $5A
