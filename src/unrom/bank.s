.exportzp bank__reg
.export bank__init, bank__conflict

.segment "ZEROPAGE"
bank__reg:
    .res 1

.segment "RODATA"
bank__conflict:
    .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta bank__reg
    sta bank__conflict

.segment "NMI_SAVE"
    lda bank__reg
    pha

.segment "NMI_RESTORE"
    pla
    sta bank__reg
    tay
    sta bank__conflict,y

.segment "IRQ_SAVE"
    lda bank__reg
    pha

.segment "IRQ_RESTORE"
    pla
    sta bank__reg
    tay
    sta bank__conflict,y
