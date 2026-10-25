.include "mmc3.inc"
.forceimport mmc3__irq_ack
.export mmc3__irq_armed

.segment "BSS"
line:
    .res 1
mmc3__irq_armed:
    .res 1

.segment "NMI_MAP"
    lda mmc3__irq_armed
    beq disarmed
    lda line
    sta REG_LATCH
    sta REG_RELOAD
    sta REG_ENABLE
disarmed:

.segment "CODE"
_mmc3_irq_at:
    sta line
    lda #1
    sta mmc3__irq_armed
    rts
