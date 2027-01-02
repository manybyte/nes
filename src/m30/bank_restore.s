.include "m30.inc"
.export bank__restore, m30__apply, m30__apply_current, m30__nmi_apply_current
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

.macro restore_bank apply
    pla
    tax
    and #CHR_FIELD
    sta m30__chr
    txa
    jsr apply
.endmacro

.segment "NMI_SAVE"
    save_bank

.segment "NMI_RESTORE"
    restore_bank m30__nmi_apply_packed

.segment "IRQ_SAVE"
    save_bank

.segment "IRQ_RESTORE"
    restore_bank m30__apply

.macro write_latch
    and #PRG_FIELD
    ora m30__chr
    ora m30__screen
    tax
    sta bank__reg
    sta bank__conflict,x
.endmacro

.segment "CODE"
bank__restore:
m30__apply_current:
    lda bank__reg
m30__apply:
    write_latch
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

; NMI_MAP and NMI_RESTORE run in the library's non-reentrant NMI,
; with IRQ masked. There is no callback between these field reads
; and the latch write; mainline and IRQ still take the retry path.
m30__nmi_apply_current:
    lda bank__reg
    and #PRG_FIELD
    ora m30__chr
m30__nmi_apply_packed:
    ; The NMI frame already holds PRG and CHR, without screen bits.
    ora m30__screen
    tax
    sta bank__reg
    sta bank__conflict,x
    rts
