.include "m30.inc"
.import _bank_mirror
.export _m30_screen

.segment "CODE"
_m30_screen:
    and #1
    ora #BANK_MIRROR_LOW    ; page 0/1 -> BANK_MIRROR_LOW/HIGH
    jmp _bank_mirror        ; both calls drive register bit 7 through one body
