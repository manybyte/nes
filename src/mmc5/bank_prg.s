.include "mmc5.inc"
.forceimport bank__restore

.segment "CODE"
_bank_prg:
    bank_switch bank__prg, $8000, MMC5_PRG_8000
