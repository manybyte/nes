.include "mmc3.inc"
.export bank__restore

.macro save
    lda bank__reg
    pha
    lda bank__prg
    pha
    lda bank__data
    pha
.endmacro

.macro restore
    pla
    sta bank__data
    ldx #DATA_REGISTER
    jsr mmc3__put
    pla
    sta bank__prg
    ldx #PRG_REGISTER
    jsr mmc3__put
    pla
    and #<~INVERT
    ora mmc3__invert
    sta bank__reg
    sta REG_SELECT
.endmacro

.segment "NMI_SAVE"
    save

.segment "NMI_RESTORE"
    restore

.segment "IRQ_SAVE"
    save

.segment "IRQ_RESTORE"
    restore

.segment "CODE"
bank__restore:
