.importzp bank__reg
.import mmc1__put_prg, mmc1__put_chr0, mmc1__put_chr1, NES_PRG_BANKS
.export bank__restore

HALF = $10

.segment "ZEROPAGE"
mmc1__half_pending:
    .res 1

.macro save_bank
    .local kept
    lda bank__reg
    pha
    lda mmc1__half_pending
    beq kept
    jsr mmc1__sync_half
kept:
.endmacro

.segment "NMI_SAVE"
    save_bank

.segment "NMI_RESTORE"
    pla
    cmp bank__reg
    beq nmi_kept
    jsr bank__restore
nmi_kept:

.segment "IRQ_SAVE"
    save_bank

.segment "IRQ_RESTORE"
    pla
    cmp bank__reg
    beq irq_kept
    jsr bank__restore
irq_kept:

.segment "CODE"
mmc1__sync_half:
    inc mmc1__half_pending
    jmp sync_pending

bank__restore:
    pha
    eor bank__reg
    and #<((NES_PRG_BANKS > 16) * HALF)
    bne cross_half
    pla
    sta bank__reg
    jmp mmc1__put_prg
cross_half:
    ; Publish only while marked pending. An interrupt can synchronize
    ; the desired mapping without clearing the enclosing transaction.
    inc mmc1__half_pending
    pla
    sta bank__reg
sync_pending:
    jsr mmc1__put_chr0
    jsr mmc1__put_chr1
    jsr mmc1__put_prg
    dec mmc1__half_pending
    rts
