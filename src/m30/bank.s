NES_LIBRARY = 1
.include "nes/bank.inc"
.export bank__init

.segment "ZEROPAGE"
bank__reg:
    .res 1
_bank_shadow = bank__reg

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta *-1                 ; zero operand, interrupts still disabled
    sta bank__reg        ; bank 0, CHR bank 0, low screen
