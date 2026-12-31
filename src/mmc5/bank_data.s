.include "mmc5.inc"
.forceimport bank__restore

.segment "CODE"
_bank_data:
    bank_switch bank__data, $A000, MMC5_PRG_A000
