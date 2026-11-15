.include "nes/bank.inc"
.export bank__init

.segment "ZEROPAGE"
bank__reg:
    .res 1
_bank_shadow = bank__reg

.segment "STARTUP_MAP"
bank__init:
    bank_prg_fixed 0        ; bank 0, CHR bank 0, low screen
