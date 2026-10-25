.importzp bank__reg
.import bank__conflict
.export bank__restore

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

.segment "CODE"
bank__restore:
