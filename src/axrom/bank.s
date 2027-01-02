NES_LIBRARY = 1
.include "nes/bank.inc"
.import bank__conflict
.export bank__init, bank__saved, bank__scratch, bank__restore

.segment "ZEROPAGE"
bank__reg:
    .res 1
_bank_shadow = bank__reg

.segment "BSS"
bank__saved:
    .res 2
bank__scratch:
    .res 2

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta bank__reg
    sta a:bank__conflict

; The interrupt core runs in bank 0, so bank 0 is mapped whenever these
; slots run: the save sets the shadow's bank to 0, which it is not when the
; interrupt landed between a bank call's shadow write and its register write,
; and the restore puts the shadow's bank back without touching the register.
.segment "NMI_SAVE"
    lda bank__reg
    pha
    and #$10
    sta bank__reg

.segment "NMI_RESTORE"
    pla
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg

.segment "IRQ_SAVE"
    lda bank__reg
    pha
    and #$10
    sta bank__reg

.segment "IRQ_RESTORE"
    pla
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg

.segment "CODE"
bank__restore:
