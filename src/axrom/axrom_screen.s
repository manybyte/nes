NES_LIBRARY = 1
.include "nes/bank.inc"
.import _bank_mirror
.export _axrom_screen

.segment "CODE"
_axrom_screen:
    and #1
    ora #BANK_MIRROR_LOW        ; page 0/1 -> BANK_MIRROR_LOW/HIGH
    jmp _bank_mirror            ; both calls drive register bit 4 through one body
