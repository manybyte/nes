.include "mmc3.inc"
.condes _mmc3_wram, 6

.segment "CODE"
_mmc3_wram:
    sta REG_WRAM
    rts
