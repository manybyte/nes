.include "mmc5.inc"
.export mmc5__irq_ack

.segment "IRQ_LIB"
mmc5__irq_ack:
    lda MMC5_IRQ_STATUS

.segment "CODE"
_mmc5_irq_ack:
    lda MMC5_IRQ_STATUS
    rts
