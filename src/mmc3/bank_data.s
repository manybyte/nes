.include "mmc3.inc"
.forceimport bank__restore

.segment "CODE"
_bank_data:
    bank_switch bank__data, $A000, DATA_REGISTER
