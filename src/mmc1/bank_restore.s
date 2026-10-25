.importzp bank__reg
.import mmc1__put_prg, mmc1__put_chr0, mmc1__put_chr1, NES_PRG_BANKS
.export bank__restore

HALF = $10

.segment "NMI_SAVE"
    lda bank__reg
    pha

.segment "NMI_RESTORE"
    pla
    cmp bank__reg
    beq nmi_kept
    jsr bank__restore
nmi_kept:

.segment "IRQ_SAVE"
    lda bank__reg
    pha

.segment "IRQ_RESTORE"
    pla
    cmp bank__reg
    beq irq_kept
    jsr bank__restore
irq_kept:

.segment "CODE"
bank__restore:
    pha
    eor bank__reg
    and #<((NES_PRG_BANKS > 16) * HALF)
    tax
    pla
    sta bank__reg
    txa
    beq same_half
    jsr mmc1__put_chr0
    jsr mmc1__put_chr1
same_half:
    jmp mmc1__put_prg
