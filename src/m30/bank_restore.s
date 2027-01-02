.include "m30.inc"
.export bank__restore, m30__apply, m30__apply_current
.exportzp m30__chr, m30__screen

.segment "ZEROPAGE"
m30__chr:    .res 1
m30__screen: .res 1

.macro save_bank
    lda bank__reg
    and #PRG_FIELD
    ora m30__chr
    pha
.endmacro

.macro restore_bank
    pla
    tax
    and #CHR_FIELD
    sta m30__chr
    txa
    jsr m30__apply
.endmacro

.segment "NMI_SAVE"
    save_bank

.segment "NMI_RESTORE"
    restore_bank

.segment "IRQ_SAVE"
    save_bank

.segment "IRQ_RESTORE"
    restore_bank

.segment "CODE"
bank__restore:
m30__apply_current:
    lda bank__reg
m30__apply:
    and #PRG_FIELD
    ora m30__chr
    ora m30__screen
    tax
    sta bank__reg
    sta bank__conflict,x
    ; A hook can alter the fields before either store. Check both the
    ; independently owned fields and the shadow after writing the latch.
    txa
    eor m30__chr
    eor m30__screen
    and #<~PRG_FIELD
    bne retry
    cpx bank__reg
    bne retry
    rts
retry:
    txa
    jmp m30__apply
