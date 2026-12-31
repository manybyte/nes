.include "mmc2.inc"
.export bank__restore

.macro save
    lda bank__prg
    pha
.endmacro

.macro restore
    pla
    sta bank__prg
    sta MMC2_PRG_BANK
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
