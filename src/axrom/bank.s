.include "nes/bank.inc"
.import bank__conflict
.export bank__init, bank__saved, bank__scratch, bank__int, bank__restore

.segment "ZEROPAGE"
bank__reg:
    .res 1
_bank_shadow = bank__reg

.segment "BSS"
bank__saved:
    .res 2
bank__scratch:
    .res 4
bank__int:
    .res 1

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta bank__reg
    sta a:bank__conflict

.segment "NMI_SAVE"
    lda bank__reg
    pha

.segment "NMI_RESTORE"
    pla
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg
    tax
    sta a:bank__conflict,x

.segment "IRQ_SAVE"
    lda bank__reg
    pha

.segment "IRQ_RESTORE"
    pla
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg
    tax
    sta a:bank__conflict,x

.segment "CODE"
bank__restore:
