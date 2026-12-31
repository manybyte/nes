.include "mmc5.inc"
.export bank__restore

.macro save
    lda bank__prg
    pha
    lda bank__data
    pha
.endmacro

.macro restore
    pla
    sta bank__data
    ora #$80
    sta MMC5_PRG_A000
    pla
    sta bank__prg
    ora #$80
    sta MMC5_PRG_8000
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
