.include "m30.inc"
.export bank__restore

.segment "NMI_SAVE"
    lda bank__reg
    pha

.segment "NMI_RESTORE"
    pla
    eor bank__reg
    and #$7F
    eor bank__reg               ; saved PRG and CHR, current screen
    sta bank__reg
    tax
    sta bank__conflict,x

.segment "IRQ_SAVE"
    lda bank__reg
    pha

.segment "IRQ_RESTORE"
    pla
    eor bank__reg
    and #$7F
    eor bank__reg               ; saved PRG and CHR, current screen
    sta bank__reg
    tax
    sta bank__conflict,x

.segment "CODE"
bank__restore:
